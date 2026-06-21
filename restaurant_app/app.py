"""
Backend Flask cho ứng dụng Quản lý Nhà hàng (Smart Menu Management).
- Dùng SQLite (file restaurant.db) khởi tạo từ schema.sql khi chạy lần đầu.
- Cung cấp các API REST mà file static/index.html gọi tới (fetch).
- Mọi thay đổi (chọn bàn, thêm món, thanh toán, chốt doanh thu...) đều
  được lưu xuống database, nên load lại trang KHÔNG bị mất dữ liệu.

Chạy:
    pip install flask
    python app.py
Sau đó mở: http://127.0.0.1:5000
"""

import json
import os
import sqlite3
from datetime import datetime

from flask import Flask, jsonify, request, send_from_directory

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DB_PATH = os.path.join(BASE_DIR, "restaurant.db")
SCHEMA_PATH = os.path.join(BASE_DIR, "schema.sql")
STATIC_DIR = os.path.join(BASE_DIR, "static")

app = Flask(__name__, static_folder=STATIC_DIR, static_url_path="")


def get_db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    return conn


def init_db_if_needed():
    """Tạo database từ schema.sql + dữ liệu mẫu nếu file restaurant.db chưa tồn tại."""
    if os.path.exists(DB_PATH):
        return
    with open(SCHEMA_PATH, "r", encoding="utf-8") as f:
        schema_sql = f.read()
    conn = sqlite3.connect(DB_PATH)
    conn.executescript(schema_sql)
    conn.commit()
    conn.close()
    print(f"[init] Đã tạo database mới tại {DB_PATH}")


# ---------------------------------------------------------------------------
# Trang chính
# ---------------------------------------------------------------------------
@app.route("/")
def index():
    return send_from_directory(STATIC_DIR, "index.html")


# ---------------------------------------------------------------------------
# API: BÀN ĂN
# ---------------------------------------------------------------------------
@app.route("/api/tables", methods=["GET"])
def get_tables():
    conn = get_db()
    rows = conn.execute("SELECT * FROM tables ORDER BY id").fetchall()
    conn.close()
    result = []
    for r in rows:
        try:
            cart = json.loads(r["cart_json"] or "[]")
        except (TypeError, ValueError):
            cart = []
        result.append({
            "id": r["id"],
            "name": r["name"],
            "size": r["size"],
            "isOccupied": bool(r["isOccupied"]),
            "isTakeaway": r["size"] == 0,
            "note": r["note"] or "",
            "cart": cart,
        })
    return jsonify(result)


@app.route("/api/tables/<int:table_id>", methods=["POST"])
def update_table(table_id):
    data = request.get_json(force=True) or {}
    is_occupied = 1 if data.get("isOccupied") else 0
    note = data.get("note", "")
    cart = data.get("cart", [])
    conn = get_db()
    conn.execute(
        "UPDATE tables SET isOccupied = ?, note = ?, cart_json = ? WHERE id = ?",
        (is_occupied, note, json.dumps(cart, ensure_ascii=False), table_id),
    )
    conn.commit()
    conn.close()
    return jsonify({"ok": True})


# ---------------------------------------------------------------------------
# API: THỰC ĐƠN / KHO HÀNG
# ---------------------------------------------------------------------------
@app.route("/api/menu", methods=["GET"])
def get_menu():
    conn = get_db()
    rows = conn.execute("SELECT * FROM menu ORDER BY id").fetchall()
    conn.close()
    result = [{
        "id": r["id"],
        "type": r["type"],
        "name": r["name"],
        "price": r["price"],
        "img": r["img"],
        "stock": r["stock"],
        "status": r["status"],
    } for r in rows]
    return jsonify(result)


@app.route("/api/menu/<int:menu_id>/stock", methods=["POST"])
def update_stock(menu_id):
    data = request.get_json(force=True) or {}
    new_stock = max(0, int(data.get("stock", 0)))
    conn = get_db()
    conn.execute("UPDATE menu SET stock = ? WHERE id = ?", (new_stock, menu_id))
    conn.commit()
    conn.close()
    return jsonify({"ok": True, "stock": new_stock})


# ---------------------------------------------------------------------------
# API: ĐƠN HÀNG
# ---------------------------------------------------------------------------
@app.route("/api/orders", methods=["GET"])
def get_orders():
    conn = get_db()
    orders = conn.execute(
        "SELECT * FROM orders ORDER BY order_id"
    ).fetchall()
    result = []
    for o in orders:
        details = conn.execute(
            """SELECT od.menu_id, od.quantity, od.price, m.name
               FROM order_details od LEFT JOIN menu m ON od.menu_id = m.id
               WHERE od.order_id = ?""",
            (o["order_id"],),
        ).fetchall()
        result.append({
            "order_id": o["order_id"],
            "table_id": o["table_id"],
            "total_price": o["total_amount"],
            "payment_method": o["payment_method"],
            "time": o["transaction_time"],
            "status": o["status"],
            "note": o["global_note"] or "",
            "items": [{
                "id": d["menu_id"],
                "name": d["name"],
                "qty": d["quantity"],
                "price": d["price"],
            } for d in details],
        })
    conn.close()
    return jsonify(result)


@app.route("/api/orders", methods=["POST"])
def create_order():
    data = request.get_json(force=True) or {}
    table_id = data.get("table_id")  # None nếu là khách mang về
    items = data.get("items", [])
    total_price = data.get("total_price", 0)
    payment_method = data.get("payment_method", "Chuyển khoản QR")
    note = data.get("note", "")

    conn = get_db()
    cur = conn.cursor()
    cur.execute(
        """INSERT INTO orders (table_id, total_amount, payment_method, global_note, status)
           VALUES (?, ?, ?, ?, 'Thành công')""",
        (table_id, total_price, payment_method, note),
    )
    order_id = cur.lastrowid

    for item in items:
        cur.execute(
            "INSERT INTO order_details (order_id, menu_id, quantity, price) VALUES (?, ?, ?, ?)",
            (order_id, item["id"], item["qty"], item["price"]),
        )
        cur.execute(
            "UPDATE menu SET stock = MAX(0, stock - ?) WHERE id = ?",
            (item["qty"], item["id"]),
        )

    # Reset trạng thái bàn sau khi thanh toán (giữ đúng logic cũ của index.html)
    if data.get("selected_table_id_for_reset") is not None:
        reset_id = data["selected_table_id_for_reset"]
        row = cur.execute("SELECT size FROM tables WHERE id = ?", (reset_id,)).fetchone()
        if row is not None:
            is_takeaway = row["size"] == 0
            if is_takeaway:
                cur.execute(
                    "UPDATE tables SET cart_json = '[]', note = '' WHERE id = ?",
                    (reset_id,),
                )
            else:
                cur.execute(
                    "UPDATE tables SET cart_json = '[]', note = '', isOccupied = 0 WHERE id = ?",
                    (reset_id,),
                )

    conn.commit()
    conn.close()
    return jsonify({"ok": True, "order_id": order_id})


# ---------------------------------------------------------------------------
# API: DOANH THU
# ---------------------------------------------------------------------------
@app.route("/api/revenue", methods=["GET"])
def get_revenue():
    conn = get_db()
    rows = conn.execute("SELECT * FROM historical_revenue ORDER BY id").fetchall()
    conn.close()
    result = []
    for r in rows:
        try:
            snapshot = json.loads(r["stock_snapshot"] or "[]")
        except (TypeError, ValueError):
            snapshot = []
        result.append({
            "timestamp": r["timestamp"],
            "total_revenue": r["daily_total_revenue"],
            "stock_snapshot": snapshot,
        })
    return jsonify(result)


@app.route("/api/revenue/close", methods=["POST"])
def close_day():
    """Tương đương executeDailyReport(): chốt doanh thu ngày, reset đơn hàng & kho."""
    conn = get_db()
    cur = conn.cursor()

    total_row = cur.execute("SELECT COALESCE(SUM(total_amount), 0) AS total FROM orders").fetchone()
    daily_total_revenue = total_row["total"]

    stock_rows = cur.execute("SELECT name, stock FROM menu").fetchall()
    stock_snapshot = [{"name": r["name"], "stock": r["stock"]} for r in stock_rows]

    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    cur.execute(
        "INSERT INTO historical_revenue (timestamp, daily_total_revenue, stock_snapshot) VALUES (?, ?, ?)",
        (timestamp, daily_total_revenue, json.dumps(stock_snapshot, ensure_ascii=False)),
    )

    # Xoá toàn bộ đơn hàng hiện tại (order_details tự xoá theo CASCADE)
    cur.execute("DELETE FROM order_details")
    cur.execute("DELETE FROM orders")

    # Đưa tồn kho về 0
    cur.execute("UPDATE menu SET stock = 0")

    # Reset toàn bộ bàn
    cur.execute("UPDATE tables SET isOccupied = 0, cart_json = '[]', note = ''")

    conn.commit()
    conn.close()
    return jsonify({"ok": True, "daily_total_revenue": daily_total_revenue})


if __name__ == "__main__":
    init_db_if_needed()
    app.run(debug=True, port=5000)
