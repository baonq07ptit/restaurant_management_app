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
