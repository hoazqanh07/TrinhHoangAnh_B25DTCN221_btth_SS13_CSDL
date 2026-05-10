DROP DATABASE IF EXISTS BTTH;
CREATE DATABASE BTTH;
USE BTTH;

CREATE TABLE Patients (
    patient_id INT PRIMARY KEY,
    full_name VARCHAR(100),
    phone VARCHAR(15),
    date_of_birth DATE
);

CREATE TABLE Services (
    service_id INT PRIMARY KEY,
    name VARCHAR(100),
    price DECIMAL(18,2)
);

CREATE TABLE Wallets (
    patient_id INT PRIMARY KEY,
    balance DECIMAL(18,2) NOT NULL DEFAULT 0,
    status VARCHAR(20) NOT NULL DEFAULT 'Active'
);

CREATE TABLE Service_Usages (
    usage_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    service_id INT NOT NULL,
    actual_price DECIMAL(18,2) DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO Patients VALUES
(1, 'Nguyen Van An', '0901111222', '1990-05-15'),
(2, 'Tran Thi Binh', '0912222333', '1985-08-20'),
(3, 'Le Hoang Cuong', '0923333444', '2000-12-01');

INSERT INTO Services VALUES
(1, 'Sieu am o bung', 200000.00),
(2, 'Xet nghiem mau', 150000.00),
(3, 'Chup X-Quang', 250000.00);

INSERT INTO Wallets VALUES
(1, 500000.00, 'Active'),
(2, 50000.00, 'Active'),
(3, 1000000.00, 'Inactive');

-- PHÂN TÍCH KIẾN TRÚC TRIGGER

-- Sự kiện:
-- BEFORE INSERT
-- Lý do:
-- Cần kiểm tra ví + tính giá trước khi dữ liệu lưu xuống DB

-- BIẾN CỤC BỘ CẦN DÙNG

-- v_service_price
-- -> Giá dịch vụ tra từ bảng Services
-- v_wallet_balance
-- -> Số dư ví bệnh nhân
-- v_wallet_status
-- -> Trạng thái ví Active / Inactive

DELIMITER //
CREATE TRIGGER AutoDeductWallet
BEFORE INSERT ON Service_Usages
FOR EACH ROW
BEGIN
    DECLARE v_service_price DECIMAL(18,2);
    DECLARE v_wallet_balance DECIMAL(18,2);
    DECLARE v_wallet_status VARCHAR(20);
    -- LẤY GIÁ DỊCH VỤ
    SELECT price
    INTO v_service_price
    FROM Services
    WHERE service_id = NEW.service_id;
    -- LẤY THÔNG TIN VÍ
    SELECT balance, status
    INTO v_wallet_balance, v_wallet_status
    FROM Wallets
    WHERE patient_id = NEW.patient_id;
    -- KIỂM TRA THẺ KHÓA
    IF v_wallet_status = 'Inactive' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'That bai: Vi tra truoc dang bi khoa';
    END IF;
	-- kiểm tra số dư
    IF v_wallet_balance < v_service_price THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'That bai: So du vi khong du de thanh toan';
    END IF;
	-- gán giá thực tế
    SET NEW.actual_price = v_service_price;
    -- trừ tiền trong ví
    UPDATE Wallets
    SET balance = balance - v_service_price
    WHERE patient_id = NEW.patient_id;
END //
DELIMITER ;


-- KIỂM THỬ

-- GIAO DỊCH HỢP LỆ
INSERT INTO Service_Usages
(patient_id, service_id)
VALUES
(1, 1);

-- Kiểm tra tiền đã bị trừ
SELECT * FROM Wallets;
SELECT * FROM Service_Usages;

-- THẺ KHÓA
INSERT INTO Service_Usages
(patient_id, service_id)
VALUES
(3, 2);
-- ERROR:
-- That bai: Vi tra truoc dang bi khoa

-- CHÁY VÍ
INSERT INTO Service_Usages
(patient_id, service_id)
VALUES
(2, 1);
-- ERROR:
-- That bai: So du vi khong du de thanh toan