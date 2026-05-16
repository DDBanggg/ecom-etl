-- 1. Bảng Sự kiện người dùng (Hứng dữ liệu từ dataset)
CREATE TABLE IF NOT EXISTS user_events (
    event_id SERIAL PRIMARY KEY,
    event_time TIMESTAMP NOT NULL,
    event_type VARCHAR(50) NOT NULL,
    product_id BIGINT NOT NULL,
    category_id BIGINT,
    category_code VARCHAR(255),
    brand VARCHAR(255),
    price DECIMAL(10, 2),
    user_id BIGINT NOT NULL,
    user_session UUID
);

-- 2. Bảng Tồn kho (Để mô phỏng CDC Update)
CREATE TABLE IF NOT EXISTS products_inventory (
    product_id BIGINT PRIMARY KEY,
    stock_quantity INTEGER NOT NULL DEFAULT 1000,
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Bật REPLICA IDENTITY FULL để Debezium bắt được cả giá trị cũ và mới
-- Điều này cực kỳ quan trọng cho việc phân tích sự thay đổi tồn kho sau này
ALTER TABLE user_events REPLICA IDENTITY FULL;
ALTER TABLE products_inventory REPLICA IDENTITY FULL;

-- Bật Publication để CDC
CREATE PUBLICATION olist_publication FOR ALL TABLES;