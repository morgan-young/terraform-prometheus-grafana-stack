#!/bin/bash
set -euxo pipefail

# Log everything from this script
exec > >(tee /var/log/user-data.log|logger -t user-data ) 2>&1

# Update OS
dnf update -y

# Install Docker
dnf install -y docker
systemctl enable --now docker
usermod -aG docker ec2-user

# Install Docker Compose plugin
mkdir -p /usr/local/lib/docker/cli-plugins
curl -SL "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-$(uname -m)" \
  -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

# Validate
docker --version
docker compose version

# --- Flask demo app bootstrap ---
dnf install -y python3 python3-pip

mkdir -p /opt/flask-demo
cat > /opt/flask-demo/app.py <<'PY'
from flask import Flask, request, jsonify

app = Flask(__name__)

MENU = {
    "margherita": 8.0,
    "pepperoni": 10.5,
    "veggie": 9.5,
    "hawaiian": 11.0
}

orders = []
next_order_id = 1


@app.get("/")
def index():
    return {
        "message": "Pizza demo API is running",
        "endpoints": ["/menu", "/order (POST)", "/orders", "/health"]
    }


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/menu")
def menu():
    return {"menu": MENU}


@app.post("/order")
def create_order():
    global next_order_id

    payload = request.get_json(silent=True) or {}
    pizza = str(payload.get("pizza", "")).lower()
    qty = int(payload.get("quantity", 1))

    if pizza not in MENU:
        return jsonify({"error": "Unknown pizza type", "available": list(MENU.keys())}), 400
    if qty < 1 or qty > 20:
        return jsonify({"error": "quantity must be between 1 and 20"}), 400

    total = round(MENU[pizza] * qty, 2)
    order = {
        "id": next_order_id,
        "pizza": pizza,
        "quantity": qty,
        "total": total,
        "status": "received"
    }
    orders.append(order)
    next_order_id += 1
    return jsonify(order), 201


@app.get("/orders")
def list_orders():
    revenue = round(sum(o["total"] for o in orders), 2)
    return {"count": len(orders), "revenue": revenue, "orders": orders}
PY

python3 -m venv /opt/flask-demo/.venv
/opt/flask-demo/.venv/bin/pip install --upgrade pip
/opt/flask-demo/.venv/bin/pip install flask gunicorn

cat > /etc/systemd/system/flask-demo.service <<'UNIT'
[Unit]
Description=Flask Demo App
After=network.target

[Service]
User=ec2-user
WorkingDirectory=/opt/flask-demo
Environment="PATH=/opt/flask-demo/.venv/bin"
ExecStart=/opt/flask-demo/.venv/bin/gunicorn -w 2 -b 0.0.0.0:5000 app:app
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
UNIT

systemctl daemon-reload
systemctl enable --now flask-demo