# Smart Menu Management – Backend Flask + SQLite

## Cấu trúc
```
restaurant_app/
├── app.py            ← Backend Flask, định nghĩa API
├── schema.sql         ← Schema + dữ liệu mẫu (tự chạy lần đầu)
├── requirements.txt
└── static/
    └── index.html     ← File giao diện gốc của bạn (đã chỉnh sửa tối thiểu)
```

## Cách chạy
```bash
cd restaurant_app
pip install -r requirements.txt
python app.py
```
Mở trình duyệt: **http://127.0.0.1:5000**

Lần đầu chạy, file `restaurant.db` sẽ tự được tạo từ `schema.sql` (đã gộp đủ
schema gốc của bạn + dữ liệu mẫu trong 4 file .sql, có sửa 1 lỗi nhỏ: file
`01_tables.sql` thiếu cột `cart_json` trong danh sách cột, và thêm bảng
`historical_revenue` bị thiếu trong `schema_sqlite.sql` gốc nhưng lại được
dùng trong `04_revenue.sql`).

Muốn làm lại từ đầu (xoá hết dữ liệu): xoá file `restaurant.db` rồi chạy lại
`python app.py`.

## Những gì đã thay đổi trong index.html
Giữ nguyên gần như toàn bộ giao diện/CSS/logic, chỉ thêm các lệnh `fetch()`
để lưu dữ liệu xuống server tại đúng những chỗ dữ liệu thay đổi:
- `loadAllDataFromDatabase()`: tải thêm đơn hàng & lịch sử doanh thu từ
  API (trước đây chỉ tải bàn + menu).
- Thêm hàm `saveTableState()`: gọi `/api/tables/<id>` mỗi khi giỏ hàng,
  trạng thái bàn, hoặc ghi chú thay đổi (thêm món, đổi số lượng, xoá giỏ,
  chuyển bàn, ghi chú món).
- `updateStock()`: gọi `/api/menu/<id>/stock` để lưu tồn kho.
- `processPaymentAndSaveOrder()`: gọi `/api/orders` (POST) để tạo đơn hàng,
  backend tự trừ kho và reset bàn, sau đó tải lại toàn bộ dữ liệu mới nhất.
- `executeDailyReport()`: gọi `/api/revenue/close` (POST) để chốt doanh thu,
  backend tự lưu lịch sử, xoá đơn hàng cũ, reset kho & bàn.
- Sửa 2 chỗ check `selectedTableId === 'mv'` / `o.table_id === 'mv'`
  (dữ liệu cũ dùng chuỗi `'mv'` cho bàn mang về) thành kiểm tra cờ
  `isTakeaway` / `table_id === null` cho khớp với dữ liệu thật từ database
  (bàn mang về là id=10, đơn hàng mang về có `table_id = NULL`).
- Đã **bỏ hoàn toàn `localStorage`** — toàn bộ trạng thái (bàn, giỏ hàng,
  đơn hàng, tồn kho, lịch sử doanh thu) nay nằm trong `restaurant.db`,
  nên load lại trang (F5) hoặc mở từ máy khác đều thấy đúng dữ liệu hiện tại.

## API tóm tắt
| Method | Endpoint | Việc làm |
|---|---|---|
| GET | /api/tables | Lấy sơ đồ bàn + giỏ hàng đang gọi |
| POST | /api/tables/<id> | Lưu trạng thái 1 bàn (occupied/note/cart) |
| GET | /api/menu | Lấy thực đơn + tồn kho |
| POST | /api/menu/<id>/stock | Cập nhật tồn kho 1 món |
| GET | /api/orders | Lấy danh sách đơn hàng hiện tại |
| POST | /api/orders | Tạo đơn hàng mới (tự trừ kho, reset bàn) |
| GET | /api/revenue | Lấy lịch sử doanh thu các ngày trước |
| POST | /api/revenue/close | Chốt doanh thu ngày (archive + reset) |

## Lưu ý
- Server Flask hiện chạy ở chế độ debug, chỉ dùng để demo/local. Khi triển khai
  thật, nên dùng WSGI server (gunicorn) và tắt `debug=True`.
- Vì file gốc đã có sẵn khung `fetch('/api/tables')`, `fetch('/api/menu')`
  nên phần lớn công việc còn lại chỉ là thêm các lệnh lưu (POST) và nối thêm
  2 API còn thiếu (orders, revenue) – không cần viết lại giao diện.
