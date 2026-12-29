"""Bounded test of the local fictional edge challenge. No external targets."""
import hashlib, json, urllib.request, urllib.error, http.cookiejar
BASE="http://127.0.0.1:8081"
jar=http.cookiejar.CookieJar()
class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl): return None
opener=urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar),NoRedirect())
def call(path,ua="DemoCrawler/1.0",body=None):
    headers={"User-Agent":ua,"Accept":"application/json"}
    if body is not None: headers["Content-Type"]="application/json"
    req=urllib.request.Request(BASE+path,headers=headers,data=None if body is None else json.dumps(body).encode())
    try:
        with opener.open(req,timeout=10) as r:return r.status,r.read()
    except urllib.error.HTTPError as e:return e.code,e.read()
results=[]
def check(name,actual,expected):
    results.append({"test":name,"status":actual,"expected":expected,"pass":actual==expected})
check("normal client ping",call("/api/ping","Mozilla/5.0")[0],200)
check("crawler without proof blocked",call("/api/ping")[0],403)
status,raw=call("/bot-challenge?format=json")
check("challenge issued",status,200)
c=json.loads(raw)
counter=next(i for i in range(1000000) if hashlib.sha256(f"{c['nonce']}:{i}".encode()).hexdigest().startswith("0"*c["difficulty"]))
check("proof accepted",call("/bot-challenge/verify",body=dict(c,counter=counter))[0],200)
check("crawler after valid proof",call("/api/ping")[0],200)
check("nonce replay rejected",call("/bot-challenge/verify",body=dict(c,counter=counter))[0],409)
code,_=call("/api/credits")
results.append({"test":"proof does not grant application login","status":code,"expected":"401 or 302/303 login redirect","pass":code in (401,302,303)})
print(json.dumps(results,indent=2))
raise SystemExit(0 if all(r["pass"] for r in results) else 1)
