-- Tạo bảng khách hàng
CREATE TABLE customers (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    credit_limit DECIMAL(12, 2) NOT NULL DEFAULT 0
);

-- Tạo bảng đơn hàng
CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    customer_id INTEGER REFERENCES customers(id),
    order_amount DECIMAL(12, 2) NOT NULL
);

CREATE OR REPLACE FUNCTION check_credit_limit()
RETURNS TRIGGER AS $$
DECLARE
    current_total_orders DECIMAL(12, 2);
    allowed_limit DECIMAL(12, 2);
BEGIN
    -- 1. Lấy hạn mức của khách hàng
    SELECT credit_limit INTO allowed_limit 
    FROM customers 
    WHERE id = NEW.customer_id;

    -- 2. Tính tổng giá trị các đơn hàng cũ (nếu chưa có đơn nào thì mặc định là 0)
    SELECT COALESCE(SUM(order_amount), 0) INTO current_total_orders 
    FROM orders 
    WHERE customer_id = NEW.customer_id;

    -- 3. Kiểm tra điều kiện
    IF (current_total_orders + NEW.order_amount) > allowed_limit THEN
        RAISE EXCEPTION 'Vượt quá hạn mức tín dụng! (Hạn mức: %, Tổng hiện tại sau khi thêm: %)', 
            allowed_limit, (current_total_orders + NEW.order_amount);
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_credit
BEFORE INSERT ON orders
FOR EACH ROW
EXECUTE FUNCTION check_credit_limit();

INSERT INTO customers (name, credit_limit) VALUES ('Nguyễn Văn A', 1000.00);
-- Khách hàng này chỉ có hạn mức tối đa là 1000.

-- Đơn hàng 600 (vẫn dưới 1000) -> Thành công
INSERT INTO orders (customer_id, order_amount) VALUES (1, 600.00);

-- Kiểm tra
SELECT * FROM orders;

-- Đơn hàng 500 (Tổng sẽ là 600 + 500 = 1100 > 1000) -> Sẽ báo lỗi
INSERT INTO orders (customer_id, order_amount) VALUES (1, 500.00);

-- Đơn hàng 2000 cho một khách hàng mới
INSERT INTO customers (name, credit_limit) VALUES ('Trần Thị B', 500.00);
INSERT INTO orders (customer_id, order_amount) VALUES (2, 2000.00);