CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    price DECIMAL(10, 2) NOT NULL,
    last_modified TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION update_last_modified()
RETURNS TRIGGER AS $$
BEGIN
    -- Gán thời gian hiện tại vào cột last_modified của hàng đang được cập nhật
    NEW.last_modified = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_update_last_modified
BEFORE UPDATE ON products
FOR EACH ROW
EXECUTE FUNCTION update_last_modified();

INSERT INTO products (name, price) 
VALUES ('Laptop Dell', 1500.00), ('iPhone 15', 1200.00);

-- Kiểm tra dữ liệu ban đầu
SELECT * FROM products;

-- Cập nhật giá
UPDATE products 
SET price = 1450.00 
WHERE name = 'Laptop Dell';

-- Kiểm tra kết quả
SELECT * FROM products;