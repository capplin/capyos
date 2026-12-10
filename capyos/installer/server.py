#!/usr/bin/env python3
"""Capy OS graphical installer: a tiny local web service.

Serves the installer screen (index.html) on 127.0.0.1:7777 and runs
install.sh --auto behind it, reporting progress. Only reachable from
this computer.
"""
import json
import os
import re
import subprocess
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
INSTALL = os.environ.get("CAPY_INSTALL_SH", os.path.join(os.path.dirname(HERE), "install.sh"))
LOG = "/tmp/capyos-install.log"
PORT = 7777

state = {"state": "idle", "pct": 0, "step": "", "error": "", "log": ""}
lock = threading.Lock()
PKG_RE = re.compile(r"\(\s*(\d+)/(\d+)\)\s+(installing|upgrading)")


def run_install():
    with open(LOG, "w") as log:
        proc = subprocess.Popen(["bash", INSTALL, "--auto"], stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                                text=True, errors="replace")
        tail = []
        for line in proc.stdout:
            log.write(line)
            log.flush()
            line = line.rstrip("\n")
            tail = (tail + [line])[-25:]
            with lock:
                if line.startswith("@@PROGRESS "):
                    _, pct, step = (line.split(" ", 2) + [""])[:3]
                    state["pct"] = max(state["pct"], float(pct))
                    state["step"] = step
                elif line.startswith("@@ERROR "):
                    state["error"] = line[8:]
                elif line.startswith("@@DONE"):
                    state["state"] = "done"
                else:
                    m = PKG_RE.search(line)
                    if m and 10 <= state["pct"] < 85:
                        n, total = int(m.group(1)), int(m.group(2))
                        state["pct"] = max(state["pct"], 10 + 74 * n / max(total, 1))
                        state["step"] = "Downloading Capy OS"
        code = proc.wait()
    with lock:
        if state["state"] != "done":
            state["state"] = "error"
            if not state["error"]:
                state["error"] = "The install stopped (code %d)." % code
            state["log"] = "\n".join(t for t in tail if not t.startswith("@@"))


def detect():
    try:
        out = subprocess.run(["bash", INSTALL, "--detect"], capture_output=True,
                             text=True, timeout=60, stdin=subprocess.DEVNULL).stdout
    except subprocess.TimeoutExpired:
        return {"error": "Looking for a drive took too long."}
    for line in out.splitlines():
        if line.startswith("{"):
            return json.loads(line)
        if line.startswith("@@ERROR "):
            return {"error": line[8:]}
    return {"error": "Couldn't find a drive to install to."}


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def send(self, code, body, ctype="application/json"):
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path in ("/", "/index.html"):
            with open(os.path.join(HERE, "index.html"), "rb") as f:
                return self.send(200, f.read(), "text/html; charset=utf-8")
        if self.path == "/api/detect":
            return self.send(200, detect())
        if self.path == "/api/status":
            with lock:
                return self.send(200, dict(state))
        self.send(404, {"error": "not found"})

    def do_POST(self):
        if self.path == "/api/install":
            with lock:
                if state["state"] == "running":
                    return self.send(200, {"ok": True})
                state.update(state="running", pct=0, step="Starting", error="", log="")
            threading.Thread(target=run_install, daemon=True).start()
            return self.send(200, {"ok": True})
        if self.path == "/api/poweroff":
            self.send(200, {"ok": True})
            subprocess.Popen(["systemctl", "poweroff"])
            return None
        if self.path == "/api/textinstaller":
            self.send(200, {"ok": True})
            open("/tmp/capyos-text-installer", "w").close()
            subprocess.Popen(["pkill", "-x", "cage"])
            return None
        self.send(404, {"error": "not found"})


if __name__ == "__main__":
    ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
