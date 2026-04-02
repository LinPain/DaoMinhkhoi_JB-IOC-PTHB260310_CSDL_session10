-- Bảng sản phẩm
CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    stock INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0) -- Ràng buộc cứng ở mức table
);

-- Bảng đơn hàng
CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(id),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    order_status VARCHAR(20) DEFAULT 'PENDING' -- PENDING, CANCELLED, COMPLETED
);

-- Chèn dữ liệu mẫu: 10 chiếc iPhone
INSERT INTO products (name, stock) VALUES ('iPhone 15', 10);

CREATE OR REPLACE FUNCTION vld_and_update_stock()
RETURNS TRIGGER AS $$
DECLARE
    current_stock INTEGER;
    diff INTEGER;
BEGIN
    -- 1. Lấy lượng tồn kho hiện tại của sản phẩm
    -- Sử dụng FOR UPDATE để tránh Race Condition (nhiều người mua cùng lúc)
    SELECT stock INTO current_stock FROM products WHERE id = COALESCE(NEW.product_id, OLD.product_id) FOR UPDATE;

    -- 2. Xử lý theo từng loại thao tác
    IF (TG_OP = 'INSERT') THEN
        -- Kiểm tra đủ hàng không
        IF current_stock < NEW.quantity THEN
            RAISE EXCEPTION 'Không đủ hàng! Còn lại: %, Yêu cầu: %', current_stock, NEW.quantity;
        END IF;
        -- Trừ kho
        UPDATE products SET stock = stock - NEW.quantity WHERE id = NEW.product_id;

    ELSIF (TG_OP = 'UPDATE') THEN
        -- Tính toán sự chênh lệch (Nếu mua thêm -> diff âm, nếu giảm bớt -> diff dương)
        -- Công thức: Lượng thay đổi = Số lượng cũ - Số lượng mới
        diff := OLD.quantity - NEW.quantity;
        
        -- Nếu là mua thêm (diff < 0), kiểm tra xem kho có đủ phần bù không
        IF (current_stock + diff) < 0 THEN
            RAISE EXCEPTION 'Cập nhật thất bại! Kho không đủ để tăng số lượng đơn hàng.';
        END IF;
        
        UPDATE products SET stock = stock + diff WHERE id = NEW.product_id;

    ELSIF (TG_OP = 'DELETE' OR (TG_OP = 'UPDATE' AND NEW.order_status = 'CANCELLED')) THEN
        -- Trả lại kho khi xóa đơn hoặc chuyển trạng thái sang CANCELLED
        UPDATE products SET stock = stock + OLD.quantity WHERE id = OLD.product_id;
    END IF;

    IF (TG_OP = 'DELETE') THEN RETURN OLD; ELSE RETURN NEW; END IF;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_order_stock_manager
BEFORE INSERT OR UPDATE OR DELETE ON orders
FOR EACH ROW
EXECUTE FUNCTION vld_and_update_stock();

-- Thử mua 15 cái trong khi chỉ có 10 cái
INSERT INTO orders (product_id, quantity) VALUES (1, 15);
-- Kết quả: ERROR: Không đủ hàng! Còn lại: 10, Yêu cầu: 15

-- Bước 1: Mua 3 cái (Kho còn 7)
INSERT INTO orders (product_id, quantity) VALUES (1, 3);

-- Bước 2: Sửa đơn hàng từ 3 lên 8 cái (Mua thêm 5 cái, kho đang có 7 -> Đủ)
UPDATE orders SET quantity = 8 WHERE id = 1;

-- Kiểm tra kho: 10 - 8 = 2 cái
SELECT * FROM products;

-- Đang mua 8 cái (kho còn 2), giờ muốn sửa đơn lên 12 cái (cần thêm 4 cái nữa)
UPDATE orders SET quantity = 12 WHERE id = 1;
-- Kết quả: ERROR: Cập nhật thất bại! Kho không đủ...

DELETE FROM orders WHERE id = 1;
-- Kiểm tra kho: Quay lại 10 cái ban đầu.
SELECT * FROM products;