CREATE DATABASE ClinicDB;
USE ClinicDB;

CREATE TABLE Medicines (
    MedicineID INT PRIMARY KEY AUTO_INCREMENT,
    MedicineName VARCHAR(100) NOT NULL,
    Unit VARCHAR(50),
    Stock INT DEFAULT 0,
    Price DECIMAL(12,2) NOT NULL,
    ExpiryDate DATE
);

CREATE TABLE Price_Changes_Log (
    LogID INT PRIMARY KEY AUTO_INCREMENT,
    MedicineID INT NOT NULL,
    OldPrice DECIMAL(12,2) NOT NULL,
    NewPrice DECIMAL(12,2) NOT NULL,
    Status VARCHAR(20) NOT NULL,
    DifferenceAmount DECIMAL(12,2) NOT NULL,
    ChangedAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_log_medicine
        FOREIGN KEY (MedicineID)
        REFERENCES Medicines(MedicineID)
);

INSERT INTO Medicines
(MedicineName, Unit, Stock, Price, ExpiryDate)
VALUES
('Paracetamol 500mg', 'Hộp', 100, 25000, '2027-12-31'),
('Amoxicillin 250mg', 'Vỉ', 80, 45000, '2026-10-15'),
('Vitamin C 1000mg', 'Lọ', 50, 120000, '2028-01-20'),
('Ibuprofen 400mg', 'Hộp', 60, 35000, '2027-05-10'),
('Omeprazole 20mg', 'Vỉ', 90, 55000, '2026-09-01');

INSERT INTO Price_Changes_Log
(MedicineID, OldPrice, NewPrice, Status, DifferenceAmount)
VALUES
(1, 20000, 25000, 'TĂNG GIÁ', 5000),
(2, 50000, 45000, 'GIẢM GIÁ', 5000),
(3, 100000, 120000, 'TĂNG GIÁ', 20000),
(4, 40000, 35000, 'GIẢM GIÁ', 5000),
(5, 50000, 55000, 'TĂNG GIÁ', 5000);



DELIMITER //

CREATE TRIGGER check_invalid_price
AFTER UPDATE ON Medicines
FOR EACH ROW
BEGIN
	IF NEW.Price <= 0 THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'Lỗi: Giá thuốc mới không hợp lệ';
    END IF;

END //

DELIMITER ;


DELIMITER //

CREATE TRIGGER price_change
AFTER UPDATE ON Medicines 
FOR EACH ROW
BEGIN
	IF NEW.Price <> OLD.Price THEN
		IF NEW.Price < OLD.Price THEN
			INSERT INTO Price_Changes_Log (MedicineID, OldPrice, NewPrice, Status, DifferenceAmount)
			VALUE ( OLD.MedicineID, OLD.Price, NEW.Price, 'GIẢM GIÁ', OLD.Price - NEW.Price);
        ELSEIF  NEW.Price > OLD.Price THEN
			INSERT INTO Price_Changes_Log (MedicineID, OldPrice, NewPrice, Status, DifferenceAmount)
			VALUE ( OLD.MedicineID, OLD.Price, NEW.Price, 'TĂNG GIÁ', NEW.Price - OLD.Price);
        END IF;
	END IF;

END //

DELIMITER ;

-- TEST 1: TĂNG GIÁ HỢP LỆ
-- Sinh log: TĂNG GIÁ
UPDATE Medicines
SET Price = 30000
WHERE MedicineID = 1;

-- TEST 2: GIẢM GIÁ HỢP LỆ
-- Sinh log: GIẢM GIÁ
UPDATE Medicines
SET Price = 40000
WHERE MedicineID = 2;

-- TEST 3: CẬP NHẬT TỒN KHO
-- KHÔNG sinh log vì giá không đổi
UPDATE Medicines
SET Stock = 120
WHERE MedicineID = 3;

-- TEST 4: GIÁ ÂM 
-- Báo lỗi: "Lỗi: Giá thuốc mới không hợp lệ"
UPDATE Medicines
SET Price = -5000
WHERE MedicineID = 4;

SELECT * FROM Medicines;
SELECT * FROM Price_Changes_Log;