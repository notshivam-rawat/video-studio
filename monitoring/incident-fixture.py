"""TEST ONLY: fictional broken frontend artifact; API ping remains healthy."""
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        pages={
            "/":("text/html","<h1>Fictional incident fixture</h1><button>Generate Video</button><script src='/jobs.js'></script>"),
            "/jobs.js":("application/javascript",'const wrongURL = "http://localhost:8000/api/generate";'),
            "/api/ping":("text/plain","Video Studio is running successfully")
        }
        if self.path not in pages:
            self.send_error(404);return
        content_type, text=pages[self.path]
        self.send_response(200);self.send_header("Content-Type",content_type);self.end_headers();self.wfile.write(text.encode())
    def log_message(self,*args): pass
ThreadingHTTPServer(("0.0.0.0",9110),Handler).serve_forever()
