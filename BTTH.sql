USE rikkeiclinicdb;

-- Phần A: Phân tích kiến trúc Trigger
-- 1. Sự kiện kích hoạt phù hợp
-- Loại Trigger
-- BEFORE INSERT

-- 2. Các biến cục bộ cần dùng
-- DECLARE v_service_price DECIMAL(18,2);
-- DECLARE v_wallet_balance DECIMAL(18,2);
-- DECLARE v_wallet_status VARCHAR(20);

-- Phần B: Triển khai Code & Kiểm thử
-- 1. Tạo Trigger AutoDeductWallet
DELIMITER //

CREATE TRIGGER AutoDeductWallet
BEFORE INSERT ON Service_Usages
FOR EACH ROW
BEGIN
    DECLARE v_service_price DECIMAL(18,2);
    DECLARE v_wallet_balance DECIMAL(18,2);
    DECLARE v_wallet_status VARCHAR(20);
    -- Lấy giá dịch vụ
    SELECT price
    INTO v_service_price
    FROM Services
    WHERE service_id = NEW.service_id;
    -- Lấy thông tin ví bệnh nhân
    SELECT balance, status
    INTO v_wallet_balance, v_wallet_status
    FROM Wallets
    WHERE patient_id = NEW.patient_id;
    
    IF v_wallet_status = 'Inactive' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thất bại: Ví trả trước đang bị khóa';
    END IF;
    
    IF v_wallet_balance < v_service_price THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thất bại: Số dư ví không đủ để thanh toán';
    END IF;
    -- Gán giá thực tế vào bảng Service_Usages
    SET NEW.actual_price = v_service_price;
    -- Trừ tiền ví
    UPDATE Wallets
    SET balance = balance - v_service_price
    WHERE patient_id = NEW.patient_id;
END //

DELIMITER ;

-- 2. Kiểm thử:
-- Trường hợp 1 — Giao dịch hợp lệ
INSERT INTO Service_Usages (patient_id, service_id)
VALUES (1, 2);

SELECT *
FROM Wallets
WHERE patient_id = 1;
-- Trường hợp 2 — Thẻ khóa
INSERT INTO Service_Usages (patient_id, service_id)
VALUES (3, 1);
-- Trường hợp 3 — Cháy ví
INSERT INTO Service_Usages (patient_id, service_id)
VALUES (2, 1); 