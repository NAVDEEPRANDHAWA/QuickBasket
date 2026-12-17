-- ============================================================
-- QUICKBASKET - FOOD & GROCERY DELIVERY SERVICE
-- Complete DBMS project implementation
-- MySQL 8.0.16+
-- Run this file in MySQL Workbench.
-- ============================================================

CREATE DATABASE IF NOT EXISTS quickbasket
  DEFAULT CHARACTER SET utf8mb4;
USE quickbasket;

-- Drop in dependency order so this script can be rerun.
DROP VIEW IF EXISTS v_order_total;
DROP VIEW IF EXISTS v_product_rating;
DROP TABLE IF EXISTS Product_Audit;
DROP TABLE IF EXISTS Review;
DROP TABLE IF EXISTS Payment;
DROP TABLE IF EXISTS Order_Item;
DROP TABLE IF EXISTS Orders;
DROP TABLE IF EXISTS Cart_Item;
DROP TABLE IF EXISTS Cart;
DROP TABLE IF EXISTS Product;
DROP TABLE IF EXISTS Coupon;
DROP TABLE IF EXISTS Delivery_Partner;
DROP TABLE IF EXISTS Category;
DROP TABLE IF EXISTS Store;
DROP TABLE IF EXISTS Address;
DROP TABLE IF EXISTS Customer;

-- 1. CUSTOMER
CREATE TABLE Customer (
  Customer_ID INT NOT NULL AUTO_INCREMENT,
  Name VARCHAR(100) NOT NULL,
  Email VARCHAR(150) NOT NULL,
  Phone VARCHAR(15) NOT NULL,
  Status ENUM('Active','Inactive') NOT NULL DEFAULT 'Active',
  PRIMARY KEY (Customer_ID),
  UNIQUE (Email),
  UNIQUE (Phone),
  CHECK (Email LIKE '%_@_%._%'),
  CHECK (Phone REGEXP '^[0-9]{10,15}$')
) ENGINE=InnoDB;

-- 2. ADDRESS
CREATE TABLE Address (
  Address_ID INT NOT NULL AUTO_INCREMENT,
  Customer_ID INT NOT NULL,
  House_No VARCHAR(30) NOT NULL,
  Street VARCHAR(120) NOT NULL,
  City VARCHAR(80) NOT NULL,
  State VARCHAR(80) NOT NULL,
  Pincode CHAR(6) NOT NULL,
  PRIMARY KEY (Address_ID),
  UNIQUE (Address_ID, Customer_ID),
  CHECK (Pincode REGEXP '^[0-9]{6}$'),
  FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- 3. STORE
CREATE TABLE Store (
  Store_ID INT NOT NULL AUTO_INCREMENT,
  Store_Name VARCHAR(120) NOT NULL,
  Type VARCHAR(50) NOT NULL,
  Phone VARCHAR(15) NOT NULL,
  Status ENUM('Active','Inactive') NOT NULL DEFAULT 'Active',
  PRIMARY KEY (Store_ID),
  UNIQUE (Phone)
) ENGINE=InnoDB;

-- 4. CATEGORY
CREATE TABLE Category (
  Category_ID INT NOT NULL AUTO_INCREMENT,
  Category_Name VARCHAR(100) NOT NULL,
  Description VARCHAR(255),
  PRIMARY KEY (Category_ID),
  UNIQUE (Category_Name)
) ENGINE=InnoDB;

-- 5. DELIVERY PARTNER
CREATE TABLE Delivery_Partner (
  Partner_ID INT NOT NULL AUTO_INCREMENT,
  Name VARCHAR(100) NOT NULL,
  Phone VARCHAR(15) NOT NULL,
  Vehicle VARCHAR(60),
  Status ENUM('Available','Busy','Inactive') NOT NULL DEFAULT 'Available',
  PRIMARY KEY (Partner_ID),
  UNIQUE (Phone)
) ENGINE=InnoDB;

-- 6. COUPON
CREATE TABLE Coupon (
  Coupon_ID INT NOT NULL AUTO_INCREMENT,
  Code VARCHAR(40) NOT NULL,
  Discount DECIMAL(5,2) NOT NULL,
  Minimum_Value DECIMAL(10,2) NOT NULL DEFAULT 0,
  Validity DATE NOT NULL,
  PRIMARY KEY (Coupon_ID),
  UNIQUE (Code),
  CHECK (Discount > 0 AND Discount <= 100),
  CHECK (Minimum_Value >= 0)
) ENGINE=InnoDB;

-- 7. PRODUCT
CREATE TABLE Product (
  Product_ID INT NOT NULL AUTO_INCREMENT,
  Store_ID INT NOT NULL,
  Category_ID INT NOT NULL,
  Product_Name VARCHAR(150) NOT NULL,
  Price DECIMAL(10,2) NOT NULL,
  Stock INT NOT NULL DEFAULT 0,
  Brand VARCHAR(100),
  Status ENUM('Available','Out of Stock','Inactive') NOT NULL DEFAULT 'Available',
  PRIMARY KEY (Product_ID),
  CHECK (Price > 0),
  CHECK (Stock >= 0),
  FOREIGN KEY (Store_ID) REFERENCES Store(Store_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  FOREIGN KEY (Category_ID) REFERENCES Category(Category_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 8. CART (one cart per customer in this project version)
CREATE TABLE Cart (
  Cart_ID INT NOT NULL AUTO_INCREMENT,
  Customer_ID INT NOT NULL,
  Created_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  Status ENUM('Active','Checked Out','Abandoned') NOT NULL DEFAULT 'Active',
  PRIMARY KEY (Cart_ID),
  UNIQUE (Customer_ID),
  FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- 9. CART ITEM (resolves Cart-Product M:N)
CREATE TABLE Cart_Item (
  Cart_ID INT NOT NULL,
  Product_ID INT NOT NULL,
  Quantity INT NOT NULL,
  Added_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (Cart_ID, Product_ID),
  CHECK (Quantity > 0),
  FOREIGN KEY (Cart_ID) REFERENCES Cart(Cart_ID)
    ON UPDATE CASCADE ON DELETE CASCADE,
  FOREIGN KEY (Product_ID) REFERENCES Product(Product_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 10. ORDERS
CREATE TABLE Orders (
  Order_ID INT NOT NULL AUTO_INCREMENT,
  Customer_ID INT NOT NULL,
  Address_ID INT NOT NULL,
  Partner_ID INT NULL,
  Coupon_ID INT NULL,
  Order_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  Total_Amount DECIMAL(10,2) NOT NULL DEFAULT 0,
  Status ENUM('Placed','Confirmed','Preparing','Out for Delivery','Delivered','Cancelled')
    NOT NULL DEFAULT 'Placed',
  PRIMARY KEY (Order_ID),
  CHECK (Total_Amount >= 0),
  FOREIGN KEY (Address_ID, Customer_ID)
    REFERENCES Address(Address_ID, Customer_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  FOREIGN KEY (Partner_ID) REFERENCES Delivery_Partner(Partner_ID)
    ON UPDATE CASCADE ON DELETE SET NULL,
  FOREIGN KEY (Coupon_ID) REFERENCES Coupon(Coupon_ID)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- 11. ORDER ITEM (weak/dependent entity)
CREATE TABLE Order_Item (
  Order_Item_ID INT NOT NULL AUTO_INCREMENT,
  Order_ID INT NOT NULL,
  Product_ID INT NOT NULL,
  Quantity INT NOT NULL,
  Unit_Price DECIMAL(10,2) NOT NULL,
  Subtotal DECIMAL(12,2) GENERATED ALWAYS AS (Quantity * Unit_Price) VIRTUAL,
  PRIMARY KEY (Order_Item_ID),
  UNIQUE (Order_ID, Product_ID),
  CHECK (Quantity > 0),
  CHECK (Unit_Price > 0),
  FOREIGN KEY (Order_ID) REFERENCES Orders(Order_ID)
    ON UPDATE CASCADE ON DELETE CASCADE,
  FOREIGN KEY (Product_ID) REFERENCES Product(Product_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 12. PAYMENT (one payment record per order)
CREATE TABLE Payment (
  Payment_ID INT NOT NULL AUTO_INCREMENT,
  Order_ID INT NOT NULL,
  Amount DECIMAL(10,2) NOT NULL,
  Method ENUM('Cash','Card','UPI','Wallet','Net Banking') NOT NULL,
  Status ENUM('Pending','Successful','Failed','Refunded') NOT NULL DEFAULT 'Pending',
  PRIMARY KEY (Payment_ID),
  UNIQUE (Order_ID),
  CHECK (Amount >= 0),
  FOREIGN KEY (Order_ID) REFERENCES Orders(Order_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 13. REVIEW
CREATE TABLE Review (
  Review_ID INT NOT NULL AUTO_INCREMENT,
  Customer_ID INT NOT NULL,
  Product_ID INT NOT NULL,
  Rating TINYINT NOT NULL,
  Review_Text TEXT,
  PRIMARY KEY (Review_ID),
  UNIQUE (Customer_ID, Product_ID),
  CHECK (Rating BETWEEN 1 AND 5),
  FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID)
    ON UPDATE CASCADE ON DELETE CASCADE,
  FOREIGN KEY (Product_ID) REFERENCES Product(Product_ID)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- PHASE 2 TRIGGERS
DELIMITER $$

CREATE TRIGGER trg_review_after_purchase
BEFORE INSERT ON Review
FOR EACH ROW
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM Orders o
    JOIN Order_Item oi ON oi.Order_ID = o.Order_ID
    WHERE o.Customer_ID = NEW.Customer_ID
      AND oi.Product_ID = NEW.Product_ID
      AND o.Status = 'Delivered'
  ) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Review not allowed: product not purchased and delivered';
  END IF;
END$$

CREATE TRIGGER trg_orders_coupon_validity
BEFORE INSERT ON Orders
FOR EACH ROW
BEGIN
  IF NEW.Coupon_ID IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM Coupon
    WHERE Coupon_ID = NEW.Coupon_ID
      AND Validity >= DATE(IFNULL(NEW.Order_Date, NOW()))
  ) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Coupon is expired or invalid';
  END IF;
END$$

CREATE TRIGGER trg_order_item_min_one
BEFORE DELETE ON Order_Item
FOR EACH ROW
BEGIN
  IF (SELECT COUNT(*) FROM Order_Item WHERE Order_ID = OLD.Order_ID) <= 1 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'An order must contain at least one item';
  END IF;
END$$

DELIMITER ;

-- VIEWS FOR DERIVED ATTRIBUTES
CREATE VIEW v_order_total AS
SELECT o.Order_ID,
       SUM(oi.Subtotal) AS Items_Total,
       IFNULL(c.Discount, 0) AS Discount_Percent,
       ROUND(SUM(oi.Subtotal) * (1 - IFNULL(c.Discount, 0) / 100), 2) AS Payable_Amount
FROM Orders o
JOIN Order_Item oi ON oi.Order_ID = o.Order_ID
LEFT JOIN Coupon c ON c.Coupon_ID = o.Coupon_ID
GROUP BY o.Order_ID, c.Discount;

CREATE VIEW v_product_rating AS
SELECT p.Product_ID, p.Product_Name,
       ROUND(AVG(r.Rating), 2) AS Avg_Rating,
       COUNT(r.Review_ID) AS Review_Count
FROM Product p
LEFT JOIN Review r ON r.Product_ID = p.Product_ID
GROUP BY p.Product_ID, p.Product_Name;

-- SAMPLE DATA
INSERT INTO Customer (Customer_ID, Name, Email, Phone, Status) VALUES
(1,'Aarav Sharma','aarav.sharma@example.com','9876543210','Active'),
(2,'Simran Kaur','simran.kaur@example.com','9812345678','Active'),
(3,'Rohan Verma','rohan.verma@example.com','9898989898','Inactive');

INSERT INTO Address (Address_ID, Customer_ID, House_No, Street, City, State, Pincode) VALUES
(1,1,'12-A','Model Town Road','Rajpura','Punjab','140401'),
(2,1,'45','Sector 17 Market','Chandigarh','Chandigarh','160017'),
(3,2,'7','Mall Road','Patiala','Punjab','147001'),
(4,3,'101','Green Avenue','Ludhiana','Punjab','141001');

INSERT INTO Store (Store_ID, Store_Name, Type, Phone, Status) VALUES
(1,'Fresh Basket Mart','Grocery','01762111111','Active'),
(2,'Spice Route Kitchen','Restaurant','01762222222','Active');

INSERT INTO Category (Category_ID, Category_Name, Description) VALUES
(1,'Fruits & Vegetables','Fresh produce'),
(2,'Dairy & Bakery','Milk, bread, butter'),
(3,'Ready Meals','Cooked food');

INSERT INTO Delivery_Partner (Partner_ID, Name, Phone, Vehicle, Status) VALUES
(1,'Gurpreet Singh','9700000001','Motorbike','Available'),
(2,'Manoj Kumar','9700000002','Scooter','Busy');

INSERT INTO Coupon (Coupon_ID, Code, Discount, Minimum_Value, Validity) VALUES
(1,'WELCOME10',10.00,200.00,'2026-12-31'),
(2,'FEAST20',20.00,500.00,'2027-11-30');

INSERT INTO Product (Product_ID, Store_ID, Category_ID, Product_Name, Price, Stock, Brand, Status) VALUES
(1,1,1,'Bananas (1 kg)',60.00,100,'Local Farm','Available'),
(2,1,2,'Full Cream Milk (1 L)',68.00,50,'Amul','Available'),
(3,1,2,'Brown Bread',45.00,0,'Britannia','Out of Stock'),
(4,2,3,'Paneer Butter Masala',280.00,20,NULL,'Available'),
(5,2,3,'Butter Naan (2 pcs)',60.00,40,NULL,'Available');

INSERT INTO Cart (Cart_ID, Customer_ID, Created_Date, Status) VALUES
(1,1,'2026-10-10 09:15:00','Active'),
(2,2,'2026-10-11 18:40:00','Checked Out');

INSERT INTO Cart_Item (Cart_ID, Product_ID, Quantity, Added_Date) VALUES
(1,1,2,'2026-10-10 09:16:00'),
(1,2,1,'2026-10-10 09:17:00'),
(2,4,1,'2026-10-11 18:41:00');

INSERT INTO Orders (Order_ID, Customer_ID, Address_ID, Partner_ID, Coupon_ID, Order_Date, Total_Amount, Status) VALUES
(1,1,1,1,1,'2026-10-05 12:30:00',230.40,'Delivered'),
(2,2,3,2,NULL,'2026-10-06 20:10:00',400.00,'Delivered'),
(3,1,2,NULL,NULL,'2026-10-14 08:00:00',68.00,'Placed');

INSERT INTO Order_Item (Order_Item_ID, Order_ID, Product_ID, Quantity, Unit_Price) VALUES
(1,1,1,2,60.00),
(2,1,2,2,68.00),
(3,2,4,1,280.00),
(4,2,5,2,60.00),
(5,3,2,1,68.00);

INSERT INTO Payment (Payment_ID, Order_ID, Amount, Method, Status) VALUES
(1,1,230.40,'UPI','Successful'),
(2,2,400.00,'Cash','Successful'),
(3,3,68.00,'Card','Pending');

-- These reviews satisfy the delivered-purchase trigger.
INSERT INTO Review (Review_ID, Customer_ID, Product_ID, Rating, Review_Text) VALUES
(1,1,1,5,'Fresh and sweet.'),
(2,1,2,4,'Good quality milk.'),
(3,2,4,5,'Tasty and well packed.');

-- PHASE 4: CURSORS, PROCEDURES, FUNCTIONS, TRIGGERS
DELIMITER $$

-- Cursor 1: Low-stock product report
CREATE PROCEDURE sp_cursor_low_stock_report()
BEGIN
  DECLARE v_done INT DEFAULT 0;
  DECLARE v_product_id INT;
  DECLARE v_product_name VARCHAR(150);
  DECLARE v_stock INT;

  DECLARE cur_low_stock CURSOR FOR
    SELECT Product_ID, Product_Name, Stock
    FROM Product
    WHERE Stock <= 10
    ORDER BY Stock, Product_ID;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    RESIGNAL;
  END;

  DROP TEMPORARY TABLE IF EXISTS tmp_low_stock_report;
  CREATE TEMPORARY TABLE tmp_low_stock_report (
    Product_ID INT,
    Product_Name VARCHAR(150),
    Stock INT
  );

  OPEN cur_low_stock;
  read_loop: LOOP
    FETCH cur_low_stock INTO v_product_id, v_product_name, v_stock;
    IF v_done = 1 THEN
      LEAVE read_loop;
    END IF;
    INSERT INTO tmp_low_stock_report VALUES (v_product_id, v_product_name, v_stock);
  END LOOP;
  CLOSE cur_low_stock;

  SELECT Product_ID, Product_Name, Stock
  FROM tmp_low_stock_report
  ORDER BY Stock, Product_ID;
END$$

-- Cursor 2: Customer delivered-order summary
CREATE PROCEDURE sp_cursor_customer_sales_report()
BEGIN
  DECLARE v_done INT DEFAULT 0;
  DECLARE v_customer_id INT;
  DECLARE v_customer_name VARCHAR(100);
  DECLARE v_order_count INT;
  DECLARE v_item_total DECIMAL(12,2);

  DECLARE cur_customer_sales CURSOR FOR
    SELECT c.Customer_ID, c.Name,
           COUNT(DISTINCT o.Order_ID),
           IFNULL(SUM(oi.Subtotal), 0)
    FROM Customer c
    LEFT JOIN Orders o
      ON o.Customer_ID = c.Customer_ID AND o.Status = 'Delivered'
    LEFT JOIN Order_Item oi ON oi.Order_ID = o.Order_ID
    GROUP BY c.Customer_ID, c.Name
    ORDER BY c.Customer_ID;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    RESIGNAL;
  END;

  DROP TEMPORARY TABLE IF EXISTS tmp_customer_sales_report;
  CREATE TEMPORARY TABLE tmp_customer_sales_report (
    Customer_ID INT,
    Customer_Name VARCHAR(100),
    Delivered_Order_Count INT,
    Delivered_Item_Total DECIMAL(12,2)
  );

  OPEN cur_customer_sales;
  read_loop: LOOP
    FETCH cur_customer_sales
      INTO v_customer_id, v_customer_name, v_order_count, v_item_total;
    IF v_done = 1 THEN
      LEAVE read_loop;
    END IF;
    INSERT INTO tmp_customer_sales_report
    VALUES (v_customer_id, v_customer_name, v_order_count, v_item_total);
  END LOOP;
  CLOSE cur_customer_sales;

  SELECT * FROM tmp_customer_sales_report ORDER BY Customer_ID;
END$$

-- Procedure 1: Safely add stock
CREATE PROCEDURE sp_add_product_stock(
  IN p_product_id INT,
  IN p_quantity INT,
  OUT p_message VARCHAR(200)
)
BEGIN
  DECLARE v_exists INT DEFAULT 0;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET p_message = 'Stock update failed; transaction rolled back';
    RESIGNAL;
  END;

  IF p_quantity IS NULL OR p_quantity <= 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Quantity must be greater than zero';
  END IF;

  START TRANSACTION;
  SELECT COUNT(*) INTO v_exists
  FROM Product WHERE Product_ID = p_product_id;

  IF v_exists = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Product does not exist';
  END IF;

  UPDATE Product
  SET Stock = Stock + p_quantity, Status = 'Available'
  WHERE Product_ID = p_product_id;

  COMMIT;
  SET p_message = 'Product stock updated successfully';
END$$

-- Procedure 2: Customer order summary
CREATE PROCEDURE sp_customer_order_summary(
  IN p_customer_id INT,
  OUT p_order_count INT,
  OUT p_total_amount DECIMAL(12,2)
)
BEGIN
  DECLARE v_exists INT DEFAULT 0;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    SET p_order_count = 0;
    SET p_total_amount = 0;
    RESIGNAL;
  END;

  SELECT COUNT(*) INTO v_exists
  FROM Customer WHERE Customer_ID = p_customer_id;

  IF v_exists = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Customer does not exist';
  END IF;

  SELECT COUNT(*), IFNULL(SUM(Total_Amount), 0)
  INTO p_order_count, p_total_amount
  FROM Orders WHERE Customer_ID = p_customer_id;
END$$

-- Function 1: Calculate order-item subtotal
CREATE FUNCTION fn_item_subtotal(
  p_quantity INT,
  p_unit_price DECIMAL(10,2)
)
RETURNS DECIMAL(12,2)
DETERMINISTIC
NO SQL
BEGIN
  IF p_quantity IS NULL OR p_quantity <= 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Quantity must be greater than zero';
  END IF;
  IF p_unit_price IS NULL OR p_unit_price <= 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Unit price must be greater than zero';
  END IF;
  RETURN ROUND(p_quantity * p_unit_price, 2);
END$$

-- Function 2: Calculate amount after discount
CREATE FUNCTION fn_discounted_amount(
  p_amount DECIMAL(12,2),
  p_discount_percent DECIMAL(5,2)
)
RETURNS DECIMAL(12,2)
DETERMINISTIC
NO SQL
BEGIN
  IF p_amount IS NULL OR p_amount < 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Amount cannot be negative or NULL';
  END IF;
  IF p_discount_percent IS NULL
     OR p_discount_percent < 0 OR p_discount_percent > 100 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Discount must be between 0 and 100';
  END IF;
  RETURN ROUND(p_amount * (1 - p_discount_percent / 100), 2);
END$$

-- Phase 4 Trigger 1: Validate stock before adding an order item
CREATE TRIGGER trg_phase4_check_order_item_stock
BEFORE INSERT ON Order_Item
FOR EACH ROW
BEGIN
  DECLARE v_stock INT DEFAULT NULL;
  DECLARE v_product_count INT DEFAULT 0;

  SELECT COUNT(*) INTO v_product_count
  FROM Product WHERE Product_ID = NEW.Product_ID;

  IF v_product_count = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Product does not exist';
  END IF;

  SELECT Stock INTO v_stock
  FROM Product WHERE Product_ID = NEW.Product_ID;

  IF NEW.Quantity > v_stock THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Insufficient stock for this product';
  END IF;
END$$

DELIMITER ;

-- Audit table and Phase 4 Trigger 2
CREATE TABLE Product_Audit (
  Audit_ID INT AUTO_INCREMENT PRIMARY KEY,
  Product_ID INT NOT NULL,
  Old_Price DECIMAL(10,2),
  New_Price DECIMAL(10,2),
  Old_Stock INT,
  New_Stock INT,
  Changed_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

DELIMITER $$
CREATE TRIGGER trg_phase4_product_update_audit
BEFORE UPDATE ON Product
FOR EACH ROW
BEGIN
  IF NEW.Price <= 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Product price must be greater than zero';
  END IF;
  IF NEW.Stock < 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Product stock cannot be negative';
  END IF;

  INSERT INTO Product_Audit
    (Product_ID, Old_Price, New_Price, Old_Stock, New_Stock)
  VALUES
    (OLD.Product_ID, OLD.Price, NEW.Price, OLD.Stock, NEW.Stock);
END$$
DELIMITER ;

-- VERIFICATION / DEMONSTRATION QUERIES
-- Customer order history with product details
SELECT o.Order_ID, o.Order_Date, p.Product_Name,
       oi.Quantity, oi.Unit_Price, oi.Subtotal
FROM Orders o
JOIN Order_Item oi ON oi.Order_ID = o.Order_ID
JOIN Product p ON p.Product_ID = oi.Product_ID
WHERE o.Customer_ID = 1
ORDER BY o.Order_ID;

-- Derived order totals and discounts
SELECT * FROM v_order_total;

-- Average rating for each product
SELECT * FROM v_product_rating;

-- Orders delivered by each delivery partner
SELECT d.Name, COUNT(o.Order_ID) AS Delivered_Orders
FROM Delivery_Partner d
LEFT JOIN Orders o
  ON o.Partner_ID = d.Partner_ID AND o.Status = 'Delivered'
GROUP BY d.Partner_ID, d.Name;

-- Sales per store
SELECT s.Store_Name, SUM(oi.Subtotal) AS Sales
FROM Store s
JOIN Product p ON p.Store_ID = s.Store_ID
JOIN Order_Item oi ON oi.Product_ID = p.Product_ID
GROUP BY s.Store_ID, s.Store_Name;

-- Phase 4 object demonstrations
CALL sp_cursor_low_stock_report();
CALL sp_cursor_customer_sales_report();

SET @msg = '';
CALL sp_add_product_stock(1, 5, @msg);
SELECT @msg AS Result;

CALL sp_customer_order_summary(1, @order_count, @total_amount);
SELECT @order_count AS Order_Count, @total_amount AS Total_Order_Amount;

SELECT fn_item_subtotal(3, 60.00) AS Subtotal;
SELECT fn_discounted_amount(500.00, 10.00) AS Payable_Amount;

SELECT Product_ID, Product_Name, Stock
FROM Product WHERE Product_ID = 1;

-- Audit demonstration (this creates an audit row)
UPDATE Product SET Price = Price + 1 WHERE Product_ID = 1;
SELECT * FROM Product_Audit ORDER BY Audit_ID DESC;

-- Inspect database objects
SHOW TABLES;
SHOW TRIGGERS;
SHOW PROCEDURE STATUS WHERE Db = DATABASE();
SHOW FUNCTION STATUS WHERE Db = DATABASE();

-- NOTE: The project rule "every order must contain at least one item"
-- is enforced by the BEFORE DELETE trigger for deletion. MySQL cannot
-- enforce a minimum child-row count with a normal CHECK constraint;
-- create an order and its line items together in one transaction.
