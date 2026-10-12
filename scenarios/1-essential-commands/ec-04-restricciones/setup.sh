#!/usr/bin/env bash
# shellcheck source=../../../lib/lab.sh
source /vagrant/lib/lab.sh
prepare

purge_unit lab-api.service legacy-proxy.service
rm -f "$ANS"/04-*

# La API necesita ~3000 descriptores abiertos (simula una caché de archivos).
cat > /usr/local/bin/lab-api <<'EOF'
#!/usr/bin/env python3
import http.server
import socketserver
import sys

cache = []
try:
    for _ in range(3000):
        cache.append(open("/dev/null"))
except OSError as e:
    sys.exit(f"lab-api: no pude abrir la caché de archivos: {e}")

class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"ok\n")

    def log_message(self, *args):
        pass

socketserver.TCPServer.allow_reuse_address = True
try:
    srv = socketserver.TCPServer(("0.0.0.0", 8080), Handler)
except OSError as e:
    sys.exit(f"lab-api: no pude escuchar en 8080: {e}")
srv.serve_forever()
EOF

# Un servicio viejo que ocupa el puerto.
cat > /usr/local/bin/legacy-proxy <<'EOF'
#!/usr/bin/env python3
import http.server

class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(503)
        self.end_headers()
        self.wfile.write(b"legacy\n")

http.server.HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
EOF
chmod 0755 /usr/local/bin/lab-api /usr/local/bin/legacy-proxy

cat > /etc/systemd/system/legacy-proxy.service <<'EOF'
[Unit]
Description=Proxy heredado

[Service]
ExecStart=/usr/local/bin/legacy-proxy
Restart=always

[Install]
WantedBy=multi-user.target
EOF

cat > /etc/systemd/system/lab-api.service <<'EOF'
[Unit]
Description=API del laboratorio
After=network.target

[Service]
ExecStart=/usr/local/bin/lab-api
LimitNOFILE=1024

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now legacy-proxy.service >/dev/null 2>&1
sleep 1
systemctl enable lab-api.service >/dev/null 2>&1
systemctl start lab-api.service >/dev/null 2>&1 || true
echo "Escenario ec-04 listo."
