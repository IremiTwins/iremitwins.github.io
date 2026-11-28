"""Loads the web export in headless Chrome, watches the console, takes a picture.
Exit 0 only if the engine started and nothing crashed. Software rendering: it tells
you the build runs in a browser, not how fast.
    python3 loop/web_check.py            (after: bash loop/build_web.sh)
"""
import http.server, socketserver, threading, functools, sys, os, time
from playwright.sync_api import sync_playwright

ROOT = "export/web"
BENIGN = ("Pointer Lock", "AudioContext", "GPU stall", "favicon")
BAD = ("SCRIPT ERROR", "Parse Error", "abort(", "RuntimeError", "Uncaught", "WebGL context lost", "not supported")

class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a, **k): pass
handler = functools.partial(Quiet, directory=ROOT)
socketserver.TCPServer.allow_reuse_address = True
srv = socketserver.TCPServer(("127.0.0.1", 0), handler)
PORT = srv.server_address[1]
threading.Thread(target=srv.serve_forever, daemon=True).start()

lines, started = [], False
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True, args=[
        "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
        "--ignore-gpu-blocklist", "--disable-background-networking", "--disable-component-update", "--no-first-run"])
    page = b.new_page(viewport={"width": 1280, "height": 720})
    page.on("console", lambda m: lines.append(m.text))
    page.on("pageerror", lambda e: lines.append("PAGEERROR " + str(e)))
    page.goto(f"http://127.0.0.1:{PORT}/index.html")
    t0 = time.time()
    while time.time() - t0 < 60:
        page.wait_for_timeout(1000)
        if any("Godot Engine" in l for l in lines):
            started = True
            break
    page.wait_for_timeout(15000)          # let the first scene load and draw
    os.makedirs("loop/shots", exist_ok=True)
    page.screenshot(path="loop/shots/web_check.png")
    b.close()
srv.shutdown()

bad = [l for l in lines if any(x in l for x in BAD) and not any(x in l for x in BENIGN)]
for l in bad[:15]: print("BAD ", l[:200])
print(f"engine started: {started}; console lines: {len(lines)}; bad: {len(bad)}")
ok = started and not bad
print("WEB CHECK OK  (look at loop/shots/web_check.png)" if ok else "WEB CHECK FAILED")
sys.exit(0 if ok else 1)
