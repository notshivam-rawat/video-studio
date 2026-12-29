"""Local educational proof-of-work challenge for suspicious demo clients.

No third-party CAPTCHA, no user credentials, no production bot-detection claim.
"""
import base64
import hashlib
import hmac
import json
import os
import secrets
import time
from http.cookies import SimpleCookie
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Lock

KEY = os.environ["BOT_CHALLENGE_SECRET"].encode()
TTL = 120
DIFFICULTY = 3
used = {}
lock = Lock()

def sign(text):
    return hmac.new(KEY, text.encode(), hashlib.sha256).hexdigest()

def make_challenge():
    nonce=secrets.token_hex(16)
    expires=int(time.time())+TTL
    return {"nonce":nonce,"expires":expires,"signature":sign(f"challenge:{nonce}:{expires}"),"difficulty":DIFFICULTY}

def verify_token(cookie):
    try:
        cookies=SimpleCookie(cookie)
        nonce, expires, sig=cookies["studio_challenge"].value.split(".")
        return int(expires)>time.time() and hmac.compare_digest(sig,sign(f"pass:{nonce}:{expires}"))
    except (KeyError, ValueError):
        return False

HTML="""<!doctype html><html><head><meta charset="utf-8"><title>Video Studio browser check</title><style>body{font:18px system-ui;background:#10243b;color:white;display:grid;place-items:center;min-height:90vh}main{max-width:560px;padding:40px;background:#203e56;border-radius:16px}button{font:inherit;padding:12px 20px;border-radius:8px}p{line-height:1.5}</style></head><body><main><h1>Video Studio — browser check</h1><p>This local demo asks selected automated clients to complete a short proof-of-work challenge. This is not a login or a real CAPTCHA.</p><button id="go">Complete check</button><p id="status"></p><script>
document.getElementById('go').onclick=async()=>{
 const status=document.getElementById('status'); status.textContent='Working…';
 try {
 const c=await (await fetch('/bot-challenge?format=json')).json();
 const encoder=new TextEncoder();
 let n=0;
 while(n<1000000){
  const h=new Uint8Array(await crypto.subtle.digest('SHA-256',encoder.encode(c.nonce+':'+n)));
  const hex=Array.from(h).map(v=>v.toString(16).padStart(2,'0')).join('');
  if(hex.startsWith('0'.repeat(c.difficulty)))break;
  n++;
 }
 const r=await fetch('/bot-challenge/verify',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({...c,counter:n})});
 status.textContent=r.ok?'Check passed. Return to the original Video Studio page.':'Check failed. Try again.';
 } catch (e) {status.textContent='Check unavailable.';}
};
</script></main></body></html>"""

class Handler(BaseHTTPRequestHandler):
    def reply(self, status, value, content_type="application/json", cookie=None):
        payload=json.dumps(value).encode() if isinstance(value,dict) else value.encode()
        self.send_response(status)
        self.send_header("Content-Type",content_type)
        self.send_header("Cache-Control","no-store")
        if cookie:
            self.send_header("Set-Cookie",cookie)
        self.end_headers()
        self.wfile.write(payload)
    def do_GET(self):
        if self.path.startswith("/bot-challenge"):
            if "format=json" in self.path:
                self.reply(200,make_challenge())
            else:
                self.reply(200,HTML,"text/html; charset=utf-8")
        elif self.path=="/check":
            if self.headers.get("X-Challenge-Required")!="1" or verify_token(self.headers.get("Cookie","")):
                self.reply(204,"","text/plain")
            else:
                self.reply(401,{"error":"challenge_required"})
        else:
            self.reply(404,{"error":"not_found"})
    def do_POST(self):
        if self.path!="/bot-challenge/verify":
            self.reply(404,{"error":"not_found"})
            return
        try:
            size=int(self.headers.get("Content-Length","0"))
            if size<1 or size>2048:
                raise ValueError("length")
            c=json.loads(self.rfile.read(size))
            nonce=c["nonce"]; expires=int(c["expires"]); signature=c["signature"]; counter=int(c["counter"])
            if len(nonce)!=32 or counter<0 or counter>=1000000:
                raise ValueError("format")
            if expires<=time.time() or expires>time.time()+TTL+2 or not hmac.compare_digest(signature,sign(f"challenge:{nonce}:{expires}")):
                raise ValueError("signature")
            if not hashlib.sha256(f"{nonce}:{counter}".encode()).hexdigest().startswith("0"*DIFFICULTY):
                raise ValueError("proof")
            with lock:
                for key,end in list(used.items()):
                    if end<=time.time(): used.pop(key,None)
                if nonce in used:
                    self.reply(409,{"error":"already_used"}); return
                if len(used)>=10000:
                    self.reply(503,{"error":"busy"}); return
                used[nonce]=expires
            end=int(time.time())+TTL
            pass_id=secrets.token_hex(16)
            token=f"{pass_id}.{end}.{sign(f'pass:{pass_id}:{end}')}"
            self.reply(200,{"ok":True},cookie=f"studio_challenge={token}; Path=/; HttpOnly; SameSite=Strict; Max-Age={TTL}")
        except (ValueError, KeyError, TypeError, json.JSONDecodeError):
            self.reply(403,{"error":"invalid_challenge"})
    def log_message(self,*args): pass
ThreadingHTTPServer(("0.0.0.0",9102),Handler).serve_forever()
