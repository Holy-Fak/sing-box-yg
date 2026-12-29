"""Run the generated H2 and H3 clients against the loopback listener from naive.sh."""
import http.client
import http.server
import json
import socket
import subprocess
import threading
import time
from pathlib import Path


class Origin(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"naive-loopback")


def check(outbound, origin_port):
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    outbound["server"] = "::1"
    outbound["tls"]["certificate_path"] = str(Path("cert.pem").resolve())
    config = {
        "inbounds": [{"type": "http", "listen": "127.0.0.1", "listen_port": port}],
        "outbounds": [outbound],
    }
    Path("client.json").write_text(json.dumps(config))
    proc = subprocess.Popen(["sing-box", "run", "-c", "client.json"])
    try:
        client = http.client.HTTPConnection("127.0.0.1", port, timeout=6)
        client.set_tunnel("127.0.0.1", origin_port)
        for _ in range(50):
            if proc.poll() is not None:
                raise RuntimeError("sing-box client failed to start")
            try:
                client.connect()
                break
            except ConnectionRefusedError:
                time.sleep(0.1)
        else:
            raise TimeoutError("client was not ready")
        client.request("GET", "/")
        assert client.getresponse().read() == b"naive-loopback"
        client.close()
        print(outbound["tag"], "passed")
    finally:
        proc.terminate()
        proc.wait(timeout=5)


with http.server.HTTPServer(("127.0.0.1", 0), Origin) as origin:
    threading.Thread(target=origin.serve_forever, daemon=True).start()
    for node in json.loads(Path("sbox.json").read_text())["outbounds"]:
        if node["type"] == "naive":
            check(node, origin.server_port)
    origin.shutdown()
