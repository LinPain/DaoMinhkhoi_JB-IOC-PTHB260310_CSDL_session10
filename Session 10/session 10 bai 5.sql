-- Bảng khách hàng
CREATE TABLE customers (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100),
    phone VARCHAR(20),
    address TEXT
);

-- Bảng log chi tiết
CREATE TABLE customers_log (
    log_id SERIAL PRIMARY KEY,
    customer_id INTEGER,
    operation VARCHAR(10),
    old_data JSONB,
    new_data JSONB,
    changed_by VARCHAR(100),
    change_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION log_customer_audit()
RETURNS TRIGGER AS $$
BEGIN
    IF (TG_OP = 'INSERT') THEN
        INSERT INTO customers_log (customer_id, operation, new_data, changed_by)
        VALUES (NEW.id, 'INSERT', to_jsonb(NEW), current_user);
        RETURN NEW;

    ELSIF (TG_OP = 'UPDATE') THEN
        INSERT INTO customers_log (customer_id, operation, old_data, new_data, changed_by)
        VALUES (NEW.id, 'UPDATE', to_jsonb(OLD), to_jsonb(NEW), current_user);
        RETURN NEW;

    ELSIF (TG_OP = 'DELETE') THEN
        INSERT INTO customers_log (customer_id, operation, old_data, changed_by)
        VALUES (OLD.id, 'DELETE', to_jsonb(OLD), current_user);
        RETURN OLD;
    END IF;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_customers_audit
AFTER INSERT OR UPDATE OR DELETE ON customers
FOR EACH ROW
EXECUTE FUNCTION log_customer_audit();

INSERT INTO customers (name, email, phone, address) 
VALUES ('Nguyễn Văn A', 'vana@gmail.com', '0901234567', 'Hà Nội');

-- Kiểm tra log
SELECT * FROM customers_log;

UPDATE customers 
SET address = 'TP. Hồ Chí Minh' 
WHERE id = 1;

-- Kiểm tra log
SELECT * FROM customers_log WHERE operation = 'UPDATE';

DELETE FROM customers WHERE id = 1;

-- Kiểm tra log để xem lại thông tin đã mất
SELECT old_data FROM customers_log WHERE operation = 'DELETE' AND customer_id = 1;