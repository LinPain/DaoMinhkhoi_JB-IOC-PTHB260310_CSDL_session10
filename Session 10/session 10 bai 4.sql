-- Tạo bảng sản phẩm
CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    stock INTEGER NOT NULL DEFAULT 0
);

-- Tạo bảng đơn hàng
CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(id),
    quantity INTEGER NOT NULL
);

-- Chèn dữ liệu mẫu
INSERT INTO products (name, stock) VALUES ('Bàn phím cơ', 50), ('Chuột không dây', 30);

CREATE OR REPLACE FUNCTION manage_stock_on_order()
RETURNS TRIGGER AS $$
BEGIN
    -- Trường hợp 1: Thêm đơn hàng mới -> Trừ kho
    IF (TG_OP = 'INSERT') THEN
        UPDATE products 
        SET stock = stock - NEW.quantity 
        WHERE id = NEW.product_id;
        RETURN NEW;

    -- Trường hợp 2: Cập nhật đơn hàng -> Tính toán chênh lệch (Delta)
    ELSIF (TG_OP = 'UPDATE') THEN
        -- Nếu đổi sản phẩm khác trong đơn hàng
        IF (OLD.product_id <> NEW.product_id) THEN
            -- Cộng lại kho cho sản phẩm cũ
            UPDATE products SET stock = stock + OLD.quantity WHERE id = OLD.product_id;
            -- Trừ kho của sản phẩm mới
            UPDATE products SET stock = stock - NEW.quantity WHERE id = NEW.product_id;
        ELSE
            -- Nếu cùng sản phẩm nhưng đổi số lượng: stock = stock + (cũ - mới)
            UPDATE products 
            SET stock = stock + (OLD.quantity - NEW.quantity)
            WHERE id = NEW.product_id;
        END IF;
        RETURN NEW;

    -- Trường hợp 3: Xóa đơn hàng -> Trả lại kho
    ELSIF (TG_OP = 'DELETE') THEN
        UPDATE products 
        SET stock = stock + OLD.quantity 
        WHERE id = OLD.product_id;
        RETURN OLD;
    END IF;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_manage_inventory
AFTER INSERT OR UPDATE OR DELETE ON orders
FOR EACH ROW
EXECUTE FUNCTION manage_stock_on_order();

-- Mua 10 bàn phím (Vốn có 50)
INSERT INTO orders (product_id, quantity) VALUES (1, 10);

-- Kiểm tra kho: Bàn phím còn lại 40
SELECT * FROM products WHERE id = 1;

-- Cập nhật đơn hàng id=1 từ 10 xuống 5
UPDATE orders SET quantity = 5 WHERE id = 1;

-- Kiểm tra kho: Bàn phím phải tăng lên 45 (vì trả lại 5 cái)
SELECT * FROM products WHERE id = 1;

-- Xóa đơn hàng id=1
DELETE FROM orders WHERE id = 1;

-- Kiểm tra kho: Bàn phím phải quay về 50 như ban đầu
SELECT * FROM products WHERE id = 1;