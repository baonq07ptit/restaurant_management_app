-- ========================================================
-- SCHEMA TỔNG HỢP CHO ỨNG DỤNG QUẢN LÝ NHÀ HÀNG
-- (Dựa trên schema_sqlite.sql do người dùng cung cấp, có bổ sung
--  bảng historical_revenue đang bị thiếu trong file gốc)
-- ========================================================

-- 1. Bảng Sơ đồ bàn ăn
CREATE TABLE IF NOT EXISTS tables (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    size INTEGER DEFAULT 2,         -- Số ghế của bàn (2, 4, 6...). size = 0 => bàn mang về
    isOccupied BOOLEAN DEFAULT 0,
    note TEXT,
    cart_json TEXT DEFAULT '[]'     -- Giỏ hàng đang gọi (chưa thanh toán) dạng JSON
);

-- 2. Bảng Danh mục Thực đơn
CREATE TABLE IF NOT EXISTS menu (
    id INTEGER PRIMARY KEY,
    type TEXT CHECK(type IN ('main', 'drink', 'dessert')) NOT NULL,
    name TEXT NOT NULL,
    price INTEGER NOT NULL,
    img TEXT,
    stock INTEGER DEFAULT 0,
    status TEXT DEFAULT 'Còn hàng'
);

-- 3. Bảng Quản lý Đơn hàng chung
CREATE TABLE IF NOT EXISTS orders (
    order_id INTEGER PRIMARY KEY AUTOINCREMENT,
    table_id INTEGER,
    total_amount INTEGER NOT NULL,
    payment_method TEXT DEFAULT 'Chuyển khoản QR',
    transaction_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status TEXT DEFAULT 'Thành công',
    global_note TEXT,
    FOREIGN KEY (table_id) REFERENCES tables(id) ON DELETE SET NULL
);

-- 4. Bảng Chi tiết từng món trong Đơn hàng
CREATE TABLE IF NOT EXISTS order_details (
    detail_id INTEGER PRIMARY KEY AUTOINCREMENT,
    order_id INTEGER,
    menu_id INTEGER,
    quantity INTEGER NOT NULL,
    price INTEGER NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (menu_id) REFERENCES menu(id)
);

-- 5. Bảng Lịch sử doanh thu (bị thiếu trong schema gốc, bổ sung để khớp với 04_revenue.sql)
CREATE TABLE IF NOT EXISTS historical_revenue (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    daily_total_revenue INTEGER NOT NULL,
    stock_snapshot TEXT
);

-- ========================================================
-- DỮ LIỆU MẪU
-- ========================================================

-- 01_tables.sql (đã sửa: thiếu cột cart_json trong danh sách cột gốc)
INSERT INTO tables (id, name, size, isOccupied, note, cart_json) VALUES
(1, 'Bàn 1', 2, 0, '', '[]'),
(2, 'Bàn 2', 2, 0, '', '[]'),
(3, 'Bàn 3', 2, 0, '', '[]'),
(4, 'Bàn 4', 4, 0, '', '[]'),
(5, 'Bàn 5', 4, 0, '', '[]'),
(6, 'Bàn 6', 4, 0, '', '[]'),
(7, 'Bàn 7', 6, 0, '', '[]'),
(8, 'Bàn 8', 6, 0, '', '[]'),
(9, 'Bàn 9', 6, 0, '', '[]'),
(10, 'Bàn mang về', 0, 0, '', '[]');

-- 02_menu.sql
INSERT INTO menu (id, type, name, price, img, stock, status) VALUES
(101, 'main', 'BÚN BÒ HUẾ', 69000, 'https://kinhdoamthuc.com/wp-content/uploads/2023/07/bun-bo-hue-1_1628650972.jpg', 50, 'Còn hàng'),
(102, 'main', 'CƠM TẤM SƯỜN', 69000, 'https://cafefcdn.com/203337114487263232/2022/12/7/photo-9-1670398141900764774990.jpg', 50, 'Còn hàng'),
(103, 'main', 'PHỞ HÀ NỘI', 59000, 'https://static.vinwonders.com/production/optimize_pho-ha-noi-2.jpg', 50, 'Còn hàng'),
(104, 'main', 'BÁNH XÈO', 49000, 'https://www.huongnghiepaau.com/wp-content/uploads/2017/02/cach-lam-banh-xeo-mien-trung.jpg', 40, 'Còn hàng'),
(105, 'main', 'GỎI CUỐN TÔM', 59000, 'https://i.ytimg.com/vi/lAOHvUGfOdM/sddefault.jpg', 40, 'Còn hàng'),
(106, 'main', 'BÚN ĐẬU MẮM TÔM', 59000, 'https://i-giadinh.vnecdn.net/2025/05/16/Bun-dau-mam-tom-6-vnexpress-17-9082-8722-1747388531.jpg', 35, 'Còn hàng'),
(107, 'main', 'BÁNH MÌ', 25000, 'https://cdn-i2.congthuong.vn/stores/news_dataimages/2024/032024/16/09/top-1-mon-sandwich-ngon-nhat-the-gioi-goi-ten-banh-my-viet-nam1710498007-182420240316092132.jpg?rt=20240316092204', 100, 'Còn hàng'),
(108, 'main', 'BÚN CHẢ', 39000, 'https://cooponline.vn/tin-tuc/wp-content/uploads/2025/10/hoc-cach-lam-bun-cha-mien-bac-chuan-ha-noi-tai-nha.png', 45, 'Còn hàng'),
(109, 'main', 'PHỞ CUỐN', 59000, 'https://cdnv2.tgdd.vn/mwg-static/common/Common/H%C3%ACnh%20m%C3%B3n%20an%20t11%20%281200%20x%20676%20px%29%20-%202025-11-24T103337.919.jpg', 30, 'Còn hàng'),
(110, 'main', 'NEM NƯỚNG', 49000, 'https://www.cleanipedia.com/images/5iwkm8ckyw6v/jLmMMPcXosJS3bzHN3VOM/00f5ae7421ecd5584451438559d86b50/Y2FjaC1sYW0tbmVtLW51b25nLmpwZw/1200w/m%E1%BB%99t-%C4%91%C4%A9a-th%E1%BB%A9c-%C4%83n-vi%E1%BB%87t-nam-v%E1%BB%9Bi-ch%E1%BA%A3-gi%C3%B2%2C-nem-n%C6%B0%E1%BB%9Bng%2C-rau-s%E1%BB%91ng-v%C3%A0-n%C6%B0%E1%BB%9Bc-ch%E1%BA%A5m..jpg', 40, 'Còn hàng'),
(201, 'drink', 'TRÀ ĐÀO CAM SẢ', 35000, 'https://cdn-merchant.vinid.net/images/gallery/vinshop-seo/1749515439_cong-thuc-pha-tra-dao-cam-sa-3.jpg', 60, 'Còn hàng'),
(202, 'drink', 'CÀ PHÊ MUỐI', 30000, 'https://cubes-asia.com/storage/blogs/2024-12/cach-lam-ca-phe-muoi-nguyen-lieu-cong-thuc-lam.jpg', 80, 'Còn hàng'),
(203, 'drink', 'NƯỚC ÉP CAM', 35000, 'https://suckhoedoisong.qltns.mediacdn.vn/324455921873985536/2022/2/19/cach-lam-nuoc-cam-ep-ngon-va-thom-ket-hop-voi-le-va-gung-5-1645248090817401855254.jpg', 50, 'Còn hàng'),
(204, 'drink', 'NƯỚC ÉP DƯA HẤU', 35000, 'https://product.hstatic.net/1000187248/product/nuoc-ep-dua-hau_88dc3c4c697742f4a7052c2a109ddd3e_grande.jpg', 50, 'Còn hàng'),
(205, 'drink', 'CHANH DÂY NHA ĐAM', 30000, 'https://bizweb.dktcdn.net/100/021/355/products/tra-xanh-chanh-leo-lo-hoi-1-28c280fd-e6ed-4ec5-864c-fe8e85175ae3.jpg?v=1570164190110', 45, 'Còn hàng'),
(206, 'drink', 'NƯỚC DỪA', 35000, 'https://production-cdn.pharmacity.io/digital/original/plain/blog/pcPvNHnI-nuoc_dua_dun_nong_co_tac_dung_gi_nhung_luu_y_quan_trong_khi_su_dung_nuoc_dua_1_753c316f21.jpg', 30, 'Còn hàng'),
(207, 'drink', 'BIA TƯƠI', 35000, 'https://thegioibiatuoi.com/wp-content/uploads/2025/11/bia-tuoi-bay-lager.jpg', 120, 'Còn hàng');

-- 03_orders.sql
INSERT INTO orders (order_id, table_id, total_amount, payment_method, global_note, status) VALUES
(1, 2, 173000, 'Chuyển khoản QR', 'Ít hành phở bò', 'Thành công');

INSERT INTO order_details (order_id, menu_id, quantity, price) VALUES
(1, 101, 1, 69000),
(1, 103, 1, 59000),
(1, 202, 1, 30000);

INSERT INTO orders (order_id, table_id, total_amount, payment_method, global_note, status) VALUES
(2, NULL, 104000, 'Chuyển khoản QR', 'Mang về, cho thêm đũa thìa', 'Thành công');

INSERT INTO order_details (order_id, menu_id, quantity, price) VALUES
(2, 102, 1, 69000),
(2, 203, 1, 35000);

-- 04_revenue.sql
INSERT INTO historical_revenue (timestamp, daily_total_revenue, stock_snapshot) VALUES
('2026-06-18 23:00:00', 4520000, '[{"name": "BÚN BÒ HUẾ", "stock": 12}, {"name": "CƠM TẤM SƯỜN", "stock": 5}, {"name": "CÀ PHÊ MUỐI", "stock": 22}]'),
('2026-06-19 23:00:00', 5120000, '[{"name": "BÚN BÒ HUẾ", "stock": 8}, {"name": "CƠM TẤM SƯỜN", "stock": 14}, {"name": "TRÀ ĐÀO CAM SẢ", "stock": 19}]');
