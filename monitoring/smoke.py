# Synthetic frontend contract check. Uses fictional test account and never creates a job.
import os, re, base64
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.request import Request, urlopen
from urllib.parse import urljoin

def check():
    base = os.environ.get("SMOKE_BASE_URL", "http://edge:8080") + "/"
    auth = base64.b64encode(("alice:" + os.environ["ALICE_PASSWORD"]).encode()).decode()
    def get(path):
        req = Request(urljoin(base,path), headers={"Authorization": "Basic " + auth})
        with urlopen(req, timeout=4) as response:
            return response.read(1024*1024).decode()
    try:
        html, js = get(""), get("jobs.js")
        frontend = html + "\n" + js
        if not ("Generate Video" in html and "/api/generate" in js):
            return 0
        if re.search(r"https?://(?:localhost|127\.0\.0\.1)(?::\d+)?/api", frontend, re.I):
            return 0
        return int("Video Studio is running successfully" in get("api/ping"))
    except Exception:
        return 0
class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/metrics":
            self.send_error(404); return
        payload = ("# TYPE studio_frontend_contract_ok gauge\nstudio_frontend_contract_ok %d\n" % check()).encode()
        self.send_response(200); self.send_header("Content-Type","text/plain; version=0.0.4")
        self.end_headers(); self.wfile.write(payload)
    def log_message(self, *args): pass
HTTPServer(("0.0.0.0", 9101), Handler).serve_forever()
