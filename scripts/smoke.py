#!/usr/bin/env python3
"""Launches Pomodoor.app, drives it with links, and checks what it sends to a pretend clock.

Run ./build.sh first. For CI: it replaces ~/.config/pixel-sign/config.json and Pomodoor's settings.
"""
import http.server, json, os, pathlib, subprocess, sys, threading, time

ROOT = pathlib.Path(__file__).resolve().parent.parent
APP = ROOT / "Pomodoor.app"
seen = []

class Clock(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args): pass
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        seen.append((self.path, body))
        reply = b'{"code":200,"message":"ok"}'
        self.send_response(200); self.send_header("Content-Length", str(len(reply))); self.end_headers()
        self.wfile.write(reply)

def running():
    return subprocess.run(["pgrep", "-x", "Pomodoor"], capture_output=True, text=True).stdout.split()

def sign(name):
    data = (ROOT / "Resources/signs/arcade" / f"{name}.gif").read_bytes()
    import base64
    return "data:image/gif;base64," + base64.b64encode(data).decode()

def expect(what, test, seconds=15):
    end = time.time() + seconds
    while time.time() < end:
        if test():
            print("ok:", what); return
        if not running():
            sys.exit(f"FAIL: Pomodoor is not running ({what})")
        time.sleep(0.2)
    sys.exit(f"FAIL: {what}\nlast requests: {[(p, str(b)[:80]) for p, b in seen[-4:]]}")

def link(url):
    seen.clear()
    subprocess.run(["open", url], check=True)

def shows(name):
    return lambda: any(b.get("image") and b["image"][0]["data"] == sign(name) for _, b in seen)

if not os.environ.get("CI"):
    sys.exit("This replaces your Pomodoor settings, so it only runs when CI is set.")
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Clock)
threading.Thread(target=server.serve_forever, daemon=True).start()
config = pathlib.Path.home() / ".config/pixel-sign/config.json"
config.parent.mkdir(parents=True, exist_ok=True)
config.write_text(json.dumps({"ip": f"127.0.0.1:{server.server_port}"}))
subprocess.run(["defaults", "delete", "io.github.rogerchappel.pomodoor"], capture_output=True)

subprocess.run(["open", str(APP)], check=True)
time.sleep(4)
if len(running()) != 1:
    sys.exit("FAIL: Pomodoor did not start")
link("pomodoor://timer/start"); expect("starting the timer shows focus", shows("focus"))
time.sleep(5); expect("still running after 5 seconds of timer", lambda: len(running()) == 1)
link("pomodoor://status/working"); expect("changing status shows working", shows("working"))
link("pomodoor://timer/skip"); expect("a break shows the break sign", shows("break"))
link("pomodoor://status/recording"); expect("recording shows during a break", shows("recording"))
link("pomodoor://clear"); expect("clearing goes back to the break sign", shows("break"))
link("pomodoor://timer/reset"); expect("resetting goes back to the clock", lambda: any(p == "/switchApp" for p, _ in seen))
link("pomodoor://status/christmas"); expect("a holiday shows its sign", shows("christmas"))
subprocess.run(["open", "-n", str(APP)]); time.sleep(4)
if len(running()) != 1:
    sys.exit(f"FAIL: {len(running())} copies are running")
print("ok: a second copy quits")
subprocess.run(["pkill", "-x", "Pomodoor"])
print("smoke ok")
