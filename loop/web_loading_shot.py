"""Pictures the web build's loading page: serves export/web slowly (so the page stays up
long enough to see) and takes pictures while it loads, at 1280x720 and in the site's
960x540 frame. Pictures land in loop/shots/loading_<width>_<n>.png.
    python3 loop/web_loading_shot.py            (after: bash loop/build_web.sh)
"""
import http.server, socketserver, threading, functools, os, time
from playwright.sync_api import sync_playwright

ROOT = "export/web"
RATE = 6_000_000      # bytes a second the big files are served at
AT = (1.2, 3.5, 6.0)  # seconds after opening the page to take each picture


class Slow(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a, **k): pass

    def copyfile(self, source, outputfile):
        try:
            while True:
                chunk = source.read(256 * 1024)
                if not chunk:
                    break
                outputfile.write(chunk)
                time.sleep(len(chunk) / RATE)
        except (BrokenPipeError, ConnectionResetError):
            pass   # the page was closed before the file was all sent


socketserver.ThreadingTCPServer.allow_reuse_address = True
srv = socketserver.ThreadingTCPServer(("127.0.0.1", 0), functools.partial(Slow, directory=ROOT))
srv.daemon_threads = True
PORT = srv.server_address[1]
threading.Thread(target=srv.serve_forever, daemon=True).start()
os.makedirs("loop/shots", exist_ok=True)
with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True, args=[
        "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
        "--ignore-gpu-blocklist", "--disable-background-networking", "--disable-component-update", "--no-first-run"])
    for w, h in ((1280, 720), (960, 540)):
        page = b.new_page(viewport={"width": w, "height": h})
        errors = []
        page.on("pageerror", lambda e: errors.append(str(e)))
        t0 = time.time()
        page.goto(f"http://127.0.0.1:{PORT}/index.html")
        for n, at in enumerate(AT):
            page.wait_for_timeout(max(0, int((at - (time.time() - t0)) * 1000)))
            page.screenshot(path=f"loop/shots/loading_{w}_{n}.png")
            print(f"SHOT loop/shots/loading_{w}_{n}.png at {time.time() - t0:.1f}s")
        print("page errors:", errors[:5])
        page.close()
    b.close()
srv.shutdown()
