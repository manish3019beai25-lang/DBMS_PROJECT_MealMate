CREATE DATABASE IF NOT EXISTS mealmate;
USE mealmate;

DROP TABLE IF EXISTS payment_status_audit;
DROP TABLE IF EXISTS review;
DROP TABLE IF EXISTS delivery;
DROP TABLE IF EXISTS payment;
DROP TABLE IF EXISTS order_item;
DROP TABLE IF EXISTS `order`;
DROP TABLE IF EXISTS menu_item;
DROP TABLE IF EXISTS menu_category;
DROP TABLE IF EXISTS restaurant_cuisine;
DROP TABLE IF EXISTS coupon;
DROP TABLE IF EXISTS address;
DROP TABLE IF EXISTS delivery_partner;
DROP TABLE IF EXISTS restaurant;
DROP TABLE IF EXISTS customer;


CREATE TABLE customer (
    Customer_ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    First_Name VARCHAR(80) NOT NULL,
    Last_Name VARCHAR(80) NOT NULL,
    Email VARCHAR(254) NULL,
    Phone_Number VARCHAR(30) NULL,
    Registration_Date DATE NOT NULL,
    Account_Status VARCHAR(20) NOT NULL DEFAULT 'Active',

    PRIMARY KEY (Customer_ID),
    UNIQUE (Email),

    CHECK (CHAR_LENGTH(TRIM(First_Name)) > 0
       AND CHAR_LENGTH(TRIM(Last_Name)) > 0),

    CHECK (
        (Email IS NOT NULL AND TRIM(Email) <> '')
        OR
        (Phone_Number IS NOT NULL AND TRIM(Phone_Number) <> '')
    ),

    CHECK (Account_Status IN ('Active','Suspended'))
);

CREATE TABLE address (
    Address_ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    Customer_ID BIGINT UNSIGNED NOT NULL,
    House_No VARCHAR(30) NOT NULL,
    Street VARCHAR(120) NOT NULL,
    Locality VARCHAR(120) NOT NULL,
    City VARCHAR(100) NOT NULL,
    State VARCHAR(100) NOT NULL,
    Pincode CHAR(6) NOT NULL,
    Address_Type VARCHAR(20) NOT NULL,

    PRIMARY KEY (Address_ID),

    FOREIGN KEY (Customer_ID)
        REFERENCES customer(Customer_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CHECK (Address_Type IN ('Home','Work','Other')),
    CHECK (Pincode REGEXP '^[0-9]{6}$')
);

CREATE TABLE restaurant (
    Restaurant_ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    Restaurant_Name VARCHAR(150) NOT NULL,
    Phone VARCHAR(30) NULL,
    Email VARCHAR(254) NULL,
    Street VARCHAR(120) NOT NULL,
    Locality VARCHAR(120) NOT NULL,
    City VARCHAR(100) NOT NULL,
    Opening_Time TIME NOT NULL,
    Closing_Time TIME NOT NULL,
    Status VARCHAR(25) NOT NULL DEFAULT 'Open',

    PRIMARY KEY (Restaurant_ID),

    CHECK (CHAR_LENGTH(TRIM(Restaurant_Name)) > 0),

    CHECK (Status IN (
        'Open',
        'Temporarily Closed',
        'Inactive'
    ))
);

CREATE TABLE restaurant_cuisine (
    Restaurant_ID BIGINT UNSIGNED NOT NULL,
    Cuisine_Type VARCHAR(60) NOT NULL,

    PRIMARY KEY (Restaurant_ID, Cuisine_Type),

    FOREIGN KEY (Restaurant_ID)
        REFERENCES restaurant(Restaurant_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CHECK (CHAR_LENGTH(TRIM(Cuisine_Type)) > 0)
);

CREATE TABLE menu_category (
    Category_ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    Restaurant_ID BIGINT UNSIGNED NOT NULL,
    Category_Name VARCHAR(100) NOT NULL,
    Description VARCHAR(500) NULL,
    Display_Order SMALLINT UNSIGNED NOT NULL DEFAULT 1,
    Active_Flag BOOLEAN NOT NULL DEFAULT TRUE,

    PRIMARY KEY (Category_ID),

    FOREIGN KEY (Restaurant_ID)
        REFERENCES restaurant(Restaurant_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    UNIQUE (Restaurant_ID, Category_Name),

    CHECK (CHAR_LENGTH(TRIM(Category_Name)) > 0),
    CHECK (Display_Order >= 1)
);

CREATE TABLE menu_item (
    Menu_Item_ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    Category_ID BIGINT UNSIGNED NOT NULL,
    Item_Name VARCHAR(150) NOT NULL,
    Description VARCHAR(500) NULL,
    Price DECIMAL(10,2) NOT NULL,
    Vegetarian_Flag BOOLEAN NOT NULL,
    Availability_Status VARCHAR(20) NOT NULL DEFAULT 'Available',
    Preparation_Time SMALLINT UNSIGNED NOT NULL,

    PRIMARY KEY (Menu_Item_ID),

    FOREIGN KEY (Category_ID)
        REFERENCES menu_category(Category_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CHECK (CHAR_LENGTH(TRIM(Item_Name)) > 0),
    CHECK (Price > 0),

    CHECK (Availability_Status IN (
        'Available',
        'Unavailable'
    )),

    CHECK (Preparation_Time >= 0)
);

CREATE TABLE coupon (
    Coupon_ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    Coupon_Code VARCHAR(40) NOT NULL,
    Description VARCHAR(500) NULL,
    Discount_Type VARCHAR(20) NOT NULL,
    Discount_Value DECIMAL(10,2) NOT NULL,
    Minimum_Order_Value DECIMAL(10,2) NOT NULL DEFAULT 0,
    Valid_From DATETIME NOT NULL,
    Valid_To DATETIME NOT NULL,
    Usage_Limit INT UNSIGNED NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Active',

    PRIMARY KEY (Coupon_ID),
    UNIQUE (Coupon_Code),

    CHECK (Discount_Type IN ('Percentage','Fixed')),

    CHECK (
        Discount_Value > 0
        AND (
            (Discount_Type = 'Percentage' AND Discount_Value <= 100)
            OR Discount_Type = 'Fixed'
        )
    ),

    CHECK (Minimum_Order_Value >= 0),
    CHECK (Valid_To > Valid_From),
    CHECK (Usage_Limit >= 1),

    CHECK (Status IN (
        'Active',
        'Inactive',
        'Expired'
    ))
);

CREATE TABLE `order` (
    Order_ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    Customer_ID BIGINT UNSIGNED NOT NULL,
    Restaurant_ID BIGINT UNSIGNED NOT NULL,
    Address_ID BIGINT UNSIGNED NOT NULL,
    Coupon_ID BIGINT UNSIGNED NULL,
    Order_DateTime DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status VARCHAR(30) NOT NULL DEFAULT 'Placed',
    Delivery_Address_Snapshot VARCHAR(700) NOT NULL,
    Subtotal DECIMAL(10,2) NOT NULL,
    Discount_Amount DECIMAL(10,2) NOT NULL DEFAULT 0,
    Delivery_Fee DECIMAL(10,2) NOT NULL DEFAULT 0,
    Special_Instruction VARCHAR(500) NULL,

    PRIMARY KEY (Order_ID),

    FOREIGN KEY (Customer_ID)
        REFERENCES customer(Customer_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    FOREIGN KEY (Restaurant_ID)
        REFERENCES restaurant(Restaurant_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    FOREIGN KEY (Address_ID)
        REFERENCES address(Address_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    FOREIGN KEY (Coupon_ID)
        REFERENCES coupon(Coupon_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CHECK (Status IN (
        'Placed',
        'Accepted',
        'Preparing',
        'Ready',
        'Out_for_Delivery',
        'Delivered',
        'Cancelled'
    )),

    CHECK (
        Subtotal >= 0
        AND Discount_Amount >= 0
        AND Delivery_Fee >= 0
        AND Discount_Amount <= Subtotal + Delivery_Fee
    ),

    CHECK (CHAR_LENGTH(TRIM(Delivery_Address_Snapshot)) > 0)
);

CREATE TABLE order_item (
    Order_ID BIGINT UNSIGNED NOT NULL,
    Order_Item_No SMALLINT UNSIGNED NOT NULL,
    Menu_Item_ID BIGINT UNSIGNED NOT NULL,
    Quantity SMALLINT UNSIGNED NOT NULL,
    Unit_Price DECIMAL(10,2) NOT NULL,
    Item_Note VARCHAR(300) NULL,

    PRIMARY KEY (Order_ID, Order_Item_No),

    FOREIGN KEY (Order_ID)
        REFERENCES `order`(Order_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    FOREIGN KEY (Menu_Item_ID)
        REFERENCES menu_item(Menu_Item_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CHECK (Order_Item_No >= 1),
    CHECK (Quantity >= 1),
    CHECK (Unit_Price > 0)
);

CREATE TABLE payment (
    Payment_ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    Order_ID BIGINT UNSIGNED NOT NULL,
    Payment_DateTime DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Amount DECIMAL(10,2) NOT NULL,
    Method VARCHAR(30) NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    Transaction_Reference VARCHAR(120) NULL,

    PRIMARY KEY (Payment_ID),

    FOREIGN KEY (Order_ID)
        REFERENCES `order`(Order_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    CHECK (Amount >= 0),

    CHECK (Method IN (
        'UPI',
        'Card',
        'Net_Banking',
        'Cash_on_Delivery'
    )),

    CHECK (Status IN (
        'Pending',
        'Successful',
        'Failed',
        'Refunded'
    ))
);

CREATE TABLE delivery_partner (
    Partner_ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    First_Name VARCHAR(80) NOT NULL,
    Last_Name VARCHAR(80) NOT NULL,
    Phone VARCHAR(30) NOT NULL,
    Vehicle_Type VARCHAR(50) NOT NULL,
    Vehicle_Number VARCHAR(30) NULL,
    Joining_Date DATE NOT NULL,
    Availability_Status VARCHAR(20) NOT NULL DEFAULT 'Available',

    PRIMARY KEY (Partner_ID),
    UNIQUE (Vehicle_Number),
    UNIQUE (Phone),

    CHECK (
        CHAR_LENGTH(TRIM(First_Name)) > 0
        AND CHAR_LENGTH(TRIM(Last_Name)) > 0
    ),

    CHECK (Availability_Status IN (
        'Available',
        'Busy',
        'Offline',
        'Suspended'
    ))
);

CREATE TABLE delivery (
    Delivery_ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    Order_ID BIGINT UNSIGNED NOT NULL,
    Partner_ID BIGINT UNSIGNED NULL,
    Assigned_DateTime DATETIME NULL,
    Pickup_DateTime DATETIME NULL,
    Out_for_Delivery_Time DATETIME NULL,
    Delivered_DateTime DATETIME NULL,
    Delivery_Status VARCHAR(25) NOT NULL DEFAULT 'Unassigned',
    Delivery_Note VARCHAR(500) NULL,

    PRIMARY KEY (Delivery_ID),
    UNIQUE (Order_ID),

    FOREIGN KEY (Order_ID)
        REFERENCES `order`(Order_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    FOREIGN KEY (Partner_ID)
        REFERENCES delivery_partner(Partner_ID)
        ON DELETE RESTRICT ON UPDATE RESTRICT,

    CHECK (Delivery_Status IN (
        'Unassigned',
        'Assigned',
        'Picked_Up',
        'Out_for_Delivery',
        'Delivered',
        'Failed'
    )),

    CHECK (
        (Pickup_DateTime IS NULL
            OR Assigned_DateTime IS NULL
            OR Pickup_DateTime >= Assigned_DateTime)

        AND

        (Out_for_Delivery_Time IS NULL
            OR Pickup_DateTime IS NULL
            OR Out_for_Delivery_Time >= Pickup_DateTime)

        AND

        (Delivered_DateTime IS NULL
            OR Out_for_Delivery_Time IS NULL
            OR Delivered_DateTime >= Out_for_Delivery_Time)
    ),

    CHECK (
        (Partner_ID IS NULL AND Delivery_Status = 'Unassigned')
        OR
        (Partner_ID IS NOT NULL AND Delivery_Status <> 'Unassigned')
    )
);

CREATE TABLE review (
    Review_ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    Customer_ID BIGINT UNSIGNED NOT NULL,
    Restaurant_ID BIGINT UNSIGNED NOT NULL,
    Order_ID BIGINT UNSIGNED NOT NULL,
    Rating TINYINT UNSIGNED NOT NULL,
    Comment VARCHAR(1000) NULL,
    Review_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Review_Status VARCHAR(20) NOT NULL DEFAULT 'Published',

    PRIMARY KEY (Review_ID),

    FOREIGN KEY (Customer_ID)
        REFERENCES customer(Customer_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    FOREIGN KEY (Restaurant_ID)
        REFERENCES restaurant(Restaurant_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    FOREIGN KEY (Order_ID)
        REFERENCES `order`(Order_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE,

    UNIQUE (Order_ID),

    CHECK (Rating BETWEEN 1 AND 5),

    CHECK (Review_Status IN (
        'Published',
        'Hidden'
    ))
);



CREATE TABLE IF NOT EXISTS payment_status_audit (
    Audit_ID BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    Payment_ID BIGINT UNSIGNED NOT NULL,
    Old_Status VARCHAR(20) NOT NULL,
    New_Status VARCHAR(20) NOT NULL,
    Changed_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (Audit_ID),

    FOREIGN KEY (Payment_ID)
        REFERENCES payment(Payment_ID)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

USE mealmate;

INSERT INTO customer
(Customer_ID, First_Name, Last_Name, Email, Phone_Number, Registration_Date, Account_Status)
VALUES
(1, 'Rahul', 'Sharma', 'rahul@gmail.com', '9876543210', '2026-01-10', 'Active'),
(2, 'Priya', 'Verma', 'priya@gmail.com', '9876543211', '2026-02-15', 'Active'),
(3, 'Aman', 'Kumar', 'aman@gmail.com', '9876543212', '2026-03-20', 'Active');

INSERT INTO restaurant
(Restaurant_ID, Restaurant_Name, Phone, Email, Street, Locality, City, Opening_Time, Closing_Time, Status)
VALUES
(1, 'Food Corner', '9876500001', 'foodcorner@gmail.com', 'Main Road', 'Sector 15', 'Chandigarh', '10:00:00', '23:00:00', 'Open'),
(2, 'Pizza House', '9876500002', 'pizzahouse@gmail.com', 'Market Road', 'Sector 20', 'Chandigarh', '11:00:00', '23:30:00', 'Open');

INSERT INTO coupon
(Coupon_ID, Coupon_Code, Description, Discount_Type, Discount_Value, Minimum_Order_Value, Valid_From, Valid_To, Usage_Limit, Status)
VALUES
(1, 'WELCOME10', 'Welcome discount', 'Percentage', 10.00, 200.00, '2026-01-01 00:00:00', '2027-12-31 23:59:59', 100, 'Active'),
(2, 'SAVE50', 'Flat discount', 'Fixed', 50.00, 300.00, '2026-01-01 00:00:00', '2027-12-31 23:59:59', 50, 'Active');

INSERT INTO delivery_partner
(Partner_ID, First_Name, Last_Name, Phone, Vehicle_Type, Vehicle_Number, Joining_Date, Availability_Status)
VALUES
(1, 'Rohit', 'Singh', '9876511111', 'Bike', 'CH01AB1234', '2025-06-01', 'Busy'),
(2, 'Karan', 'Mehta', '9876522222', 'Scooter', 'CH01CD5678', '2025-08-15', 'Available'),
(3, 'Vikas', 'Sharma', '9876533333', 'Bike', 'CH01EF9012', '2025-09-10', 'Available');

INSERT INTO address
(Address_ID, Customer_ID, House_No, Street, Locality, City, State, Pincode, Address_Type)
VALUES
(1, 1, '101', 'Main Road', 'Sector 15', 'Chandigarh', 'Punjab', '160015', 'Home'),
(2, 2, '202', 'Park Street', 'Sector 20', 'Chandigarh', 'Punjab', '160020', 'Home'),
(3, 3, '303', 'College Road', 'Sector 12', 'Chandigarh', 'Punjab', '160012', 'Work');

INSERT INTO restaurant_cuisine
(Restaurant_ID, Cuisine_Type)
VALUES
(1, 'Indian'),
(1, 'Chinese'),
(2, 'Italian'),
(2, 'Fast Food');

INSERT INTO menu_category
(Category_ID, Restaurant_ID, Category_Name, Description, Display_Order, Active_Flag)
VALUES
(1, 1, 'Main Course', 'Main course dishes', 1, TRUE),
(2, 1, 'Drinks', 'Beverages', 2, TRUE),
(3, 2, 'Pizza', 'Different types of pizza', 1, TRUE),
(4, 2, 'Sides', 'Side dishes', 2, TRUE);

INSERT INTO menu_item
(Menu_Item_ID, Category_ID, Item_Name, Description, Price, Vegetarian_Flag, Availability_Status, Preparation_Time)
VALUES
(1, 1, 'Paneer Butter Masala', 'Paneer in creamy gravy', 250.00, TRUE, 'Available', 25),
(2, 1, 'Veg Fried Rice', 'Chinese fried rice', 180.00, TRUE, 'Available', 15),
(3, 2, 'Cold Coffee', 'Chilled coffee', 100.00, TRUE, 'Available', 10),
(4, 3, 'Margherita Pizza', 'Classic cheese pizza', 300.00, TRUE, 'Available', 20),
(5, 3, 'Farmhouse Pizza', 'Vegetable loaded pizza', 400.00, TRUE, 'Available', 25),
(6, 4, 'Garlic Bread', 'Toasted garlic bread', 120.00, TRUE, 'Available', 12);

INSERT INTO `order`
(Order_ID, Customer_ID, Restaurant_ID, Address_ID, Coupon_ID, Order_DateTime, Status, Delivery_Address_Snapshot, Subtotal, Discount_Amount, Delivery_Fee, Special_Instruction)
VALUES
(1, 1, 1, 1, 1, '2026-12-10 12:00:00', 'Delivered', '101 Main Road, Sector 15, Chandigarh', 430.00, 43.00, 30.00, 'Less spicy'),
(2, 2, 2, 2, NULL, '2026-12-11 13:00:00', 'Preparing', '202 Park Street, Sector 20, Chandigarh', 420.00, 0.00, 30.00, 'Extra cheese'),
(3, 3, 1, 3, 2, '2026-12-12 18:00:00', 'Placed', '303 College Road, Sector 12, Chandigarh', 350.00, 50.00, 30.00, 'No onions');

INSERT INTO order_item
(Order_ID, Order_Item_No, Menu_Item_ID, Quantity, Unit_Price, Item_Note)
VALUES
(1, 1, 1, 1, 250.00, 'Less spicy'),
(1, 2, 2, 1, 180.00, NULL),
(2, 1, 4, 1, 300.00, 'Extra cheese'),
(2, 2, 6, 1, 120.00, NULL),
(3, 1, 1, 1, 250.00, 'No onions'),
(3, 2, 3, 1, 100.00, NULL);

INSERT INTO payment
(Payment_ID, Order_ID, Payment_DateTime, Amount, Method, Status, Transaction_Reference)
VALUES
(1, 1, '2026-12-10 12:05:00', 417.00, 'UPI', 'Successful', 'TXN1001'),
(2, 2, '2026-12-11 13:05:00', 450.00, 'Card', 'Pending', 'TXN1002'),
(3, 3, '2026-12-12 18:05:00', 330.00, 'Cash_on_Delivery', 'Pending', 'TXN1003');

INSERT INTO delivery
(Delivery_ID, Order_ID, Partner_ID, Assigned_DateTime, Pickup_DateTime, Out_for_Delivery_Time, Delivered_DateTime, Delivery_Status, Delivery_Note)
VALUES
(1, 1, 2, '2026-12-10 12:10:00', '2026-12-10 12:25:00', '2026-12-10 12:35:00', '2026-12-10 12:55:00', 'Delivered', 'Delivered successfully'),
(2, 2, 1, '2026-12-11 13:10:00', NULL, NULL, NULL, 'Assigned', 'Order assigned'),
(3, 3, NULL, NULL, NULL, NULL, NULL, 'Unassigned', 'Waiting for partner');

DROP PROCEDURE IF EXISTS sp_partner_workload_report;

DELIMITER $$

CREATE PROCEDURE sp_partner_workload_report()
main: BEGIN

    DECLARE v_done INT DEFAULT 0;
    DECLARE v_partner_id BIGINT UNSIGNED;
    DECLARE v_name VARCHAR(161);
    DECLARE v_availability VARCHAR(20);
    DECLARE v_total INT DEFAULT 0;
    DECLARE v_active INT DEFAULT 0;
    DECLARE v_workload VARCHAR(20);

    DECLARE cur_partner CURSOR FOR
        SELECT Partner_ID,
               CONCAT(First_Name, ' ', Last_Name),
               Availability_Status
        FROM delivery_partner
        ORDER BY Partner_ID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_done = 1;

    DROP TEMPORARY TABLE IF EXISTS tmp_partner_workload;

    CREATE TEMPORARY TABLE tmp_partner_workload (
        Partner_ID BIGINT UNSIGNED,
        Partner_Name VARCHAR(161),
        Availability_Status VARCHAR(20),
        Total_Deliveries INT,
        Active_Deliveries INT,
        Workload_Label VARCHAR(20)
    );

    OPEN cur_partner;

    partner_loop: LOOP

        FETCH cur_partner
        INTO v_partner_id, v_name, v_availability;

        IF v_done = 1 THEN
            LEAVE partner_loop;
        END IF;

        SELECT COUNT(*),
               COALESCE(SUM(Delivery_Status IN (
                   'Assigned',
                   'Picked_Up',
                   'Out_for_Delivery'
               )), 0)
        INTO v_total, v_active
        FROM delivery
        WHERE Partner_ID = v_partner_id;

        SET v_workload = CASE
            WHEN v_availability IN ('Offline','Suspended')
                THEN v_availability
            WHEN v_active = 0
                THEN 'No Active Work'
            WHEN v_active >= 3
                THEN 'High Workload'
            ELSE 'Normal Workload'
        END;

        INSERT INTO tmp_partner_workload
        VALUES (
            v_partner_id,
            v_name,
            v_availability,
            v_total,
            v_active,
            v_workload
        );

    END LOOP;

    CLOSE cur_partner;

    SELECT *
    FROM tmp_partner_workload
    ORDER BY Active_Deliveries DESC, Partner_ID;

    DROP TEMPORARY TABLE IF EXISTS tmp_partner_workload;

END$$

DELIMITER ;


DROP PROCEDURE IF EXISTS sp_restaurant_order_report;

DELIMITER $$

CREATE PROCEDURE sp_restaurant_order_report()
main: BEGIN

    DECLARE v_done INT DEFAULT 0;
    DECLARE v_restaurant_id BIGINT UNSIGNED;
    DECLARE v_restaurant_name VARCHAR(150);
    DECLARE v_orders INT DEFAULT 0;
    DECLARE v_delivered INT DEFAULT 0;
    DECLARE v_cancelled INT DEFAULT 0;
    DECLARE v_collected DECIMAL(12,2) DEFAULT 0.00;

    DECLARE cur_restaurant CURSOR FOR
        SELECT Restaurant_ID, Restaurant_Name
        FROM restaurant
        ORDER BY Restaurant_ID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_done = 1;

    DROP TEMPORARY TABLE IF EXISTS tmp_restaurant_report;

    CREATE TEMPORARY TABLE tmp_restaurant_report (
        Restaurant_ID BIGINT UNSIGNED,
        Restaurant_Name VARCHAR(150),
        Total_Orders INT,
        Delivered_Orders INT,
        Cancelled_Orders INT,
        Successful_Payments DECIMAL(12,2)
    );

    OPEN cur_restaurant;

    restaurant_loop: LOOP

        FETCH cur_restaurant
        INTO v_restaurant_id, v_restaurant_name;

        IF v_done = 1 THEN
            LEAVE restaurant_loop;
        END IF;

        SELECT COUNT(*),
               COALESCE(SUM(Status = 'Delivered'), 0),
               COALESCE(SUM(Status = 'Cancelled'), 0)
        INTO v_orders, v_delivered, v_cancelled
        FROM `order`
        WHERE Restaurant_ID = v_restaurant_id;

        SELECT COALESCE(SUM(p.Amount), 0.00)
        INTO v_collected
        FROM payment p
        JOIN `order` o ON o.Order_ID = p.Order_ID
        WHERE o.Restaurant_ID = v_restaurant_id
          AND p.Status = 'Successful';

        INSERT INTO tmp_restaurant_report
        VALUES (
            v_restaurant_id,
            v_restaurant_name,
            v_orders,
            v_delivered,
            v_cancelled,
            v_collected
        );

    END LOOP;

    CLOSE cur_restaurant;

    SELECT *
    FROM tmp_restaurant_report
    ORDER BY Successful_Payments DESC, Restaurant_ID;

    DROP TEMPORARY TABLE IF EXISTS tmp_restaurant_report;

END$$

DELIMITER ;

DROP PROCEDURE IF EXISTS sp_assign_delivery;

DELIMITER $$

CREATE PROCEDURE sp_assign_delivery(
    IN p_delivery_id BIGINT UNSIGNED,
    IN p_partner_id BIGINT UNSIGNED
)
main: BEGIN

    DECLARE v_delivery_count INT DEFAULT 0;
    DECLARE v_partner_count INT DEFAULT 0;
    DECLARE v_delivery_status VARCHAR(25);
    DECLARE v_partner_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_delivery_id IS NULL OR p_partner_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Delivery ID and Partner ID are required';
    END IF;

    SELECT COUNT(*)
    INTO v_delivery_count
    FROM delivery
    WHERE Delivery_ID = p_delivery_id;

    IF v_delivery_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Delivery does not exist';
    END IF;

    SELECT Delivery_Status
    INTO v_delivery_status
    FROM delivery
    WHERE Delivery_ID = p_delivery_id;

    IF v_delivery_status <> 'Unassigned' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Only an Unassigned delivery can be assigned';
    END IF;

    SELECT COUNT(*)
    INTO v_partner_count
    FROM delivery_partner
    WHERE Partner_ID = p_partner_id;

    IF v_partner_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Delivery partner does not exist';
    END IF;

    SELECT Availability_Status
    INTO v_partner_status
    FROM delivery_partner
    WHERE Partner_ID = p_partner_id;

    IF v_partner_status <> 'Available' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Partner is not Available';
    END IF;

    START TRANSACTION;

    UPDATE delivery
    SET Partner_ID = p_partner_id,
        Assigned_DateTime = CURRENT_TIMESTAMP,
        Delivery_Status = 'Assigned'
    WHERE Delivery_ID = p_delivery_id
      AND Delivery_Status = 'Unassigned';

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Delivery was assigned by another operation';
    END IF;

    UPDATE delivery_partner
    SET Availability_Status = 'Busy'
    WHERE Partner_ID = p_partner_id
      AND Availability_Status = 'Available';

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Partner availability changed; assignment cancelled';
    END IF;

    COMMIT;

    SELECT 'Delivery assigned successfully' AS Message,
           p_delivery_id AS Delivery_ID,
           p_partner_id AS Partner_ID;

END$$

DELIMITER ;



DROP PROCEDURE IF EXISTS sp_update_delivery_status;

DELIMITER $$

CREATE PROCEDURE sp_update_delivery_status(
    IN p_delivery_id BIGINT UNSIGNED,
    IN p_new_status VARCHAR(25)
)
main: BEGIN

    DECLARE v_count INT DEFAULT 0;
    DECLARE v_current_status VARCHAR(25);
    DECLARE v_partner_id BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_order_id BIGINT UNSIGNED;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_delivery_id IS NULL OR p_new_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Delivery ID and new status are required';
    END IF;

    IF p_new_status NOT IN (
        'Picked_Up',
        'Out_for_Delivery',
        'Delivered',
        'Failed'
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Unsupported delivery status transition';
    END IF;

    SELECT COUNT(*)
    INTO v_count
    FROM delivery
    WHERE Delivery_ID = p_delivery_id;

    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Delivery does not exist';
    END IF;

    SELECT Delivery_Status, Partner_ID, Order_ID
    INTO v_current_status, v_partner_id, v_order_id
    FROM delivery
    WHERE Delivery_ID = p_delivery_id;

    IF v_partner_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Delivery has no assigned partner';
    END IF;

    IF (p_new_status = 'Picked_Up'
            AND v_current_status <> 'Assigned')

        OR (p_new_status = 'Out_for_Delivery'
            AND v_current_status <> 'Picked_Up')

        OR (p_new_status = 'Delivered'
            AND v_current_status <> 'Out_for_Delivery')

        OR (p_new_status = 'Failed'
            AND v_current_status NOT IN (
                'Assigned',
                'Picked_Up',
                'Out_for_Delivery'
            )) THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid delivery status sequence';

    END IF;

    START TRANSACTION;

    UPDATE delivery
    SET Delivery_Status = p_new_status,

        Pickup_DateTime = CASE
            WHEN p_new_status = 'Picked_Up'
            THEN CURRENT_TIMESTAMP
            ELSE Pickup_DateTime
        END,

        Out_for_Delivery_Time = CASE
            WHEN p_new_status = 'Out_for_Delivery'
            THEN CURRENT_TIMESTAMP
            ELSE Out_for_Delivery_Time
        END,

        Delivered_DateTime = CASE
            WHEN p_new_status = 'Delivered'
            THEN CURRENT_TIMESTAMP
            ELSE Delivered_DateTime
        END

    WHERE Delivery_ID = p_delivery_id;

    IF p_new_status = 'Out_for_Delivery' THEN

        UPDATE `order`
        SET Status = 'Out_for_Delivery'
        WHERE Order_ID = v_order_id;

    ELSEIF p_new_status = 'Delivered' THEN

        UPDATE `order`
        SET Status = 'Delivered'
        WHERE Order_ID = v_order_id;

        UPDATE delivery_partner
        SET Availability_Status = 'Available'
        WHERE Partner_ID = v_partner_id;

    ELSEIF p_new_status = 'Failed' THEN

        UPDATE delivery_partner
        SET Availability_Status = 'Available'
        WHERE Partner_ID = v_partner_id;

    END IF;

    COMMIT;

    SELECT 'Delivery status updated' AS Message,
           p_delivery_id AS Delivery_ID,
           p_new_status AS Delivery_Status;

END$$

DELIMITER ;


DROP FUNCTION IF EXISTS fn_order_amount_due;

DELIMITER $$

CREATE FUNCTION fn_order_amount_due(
    p_order_id BIGINT UNSIGNED
)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN

    DECLARE v_order_count INT DEFAULT 0;
    DECLARE v_total DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_paid DECIMAL(10,2) DEFAULT 0.00;

    IF p_order_id IS NULL OR p_order_id = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'A valid Order ID is required';
    END IF;

    SELECT COUNT(*)
    INTO v_order_count
    FROM `order`
    WHERE Order_ID = p_order_id;

    IF v_order_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order does not exist';
    END IF;

    SELECT (Subtotal + Delivery_Fee - Discount_Amount)
    INTO v_total
    FROM `order`
    WHERE Order_ID = p_order_id;

    SELECT COALESCE(SUM(Amount), 0.00)
    INTO v_paid
    FROM payment
    WHERE Order_ID = p_order_id
      AND Status = 'Successful';

    RETURN GREATEST(0.00, v_total - v_paid);

END$$

DELIMITER ;


DROP FUNCTION IF EXISTS fn_delivery_progress;

DELIMITER $$

CREATE FUNCTION fn_delivery_progress(
    p_order_id BIGINT UNSIGNED
)
RETURNS VARCHAR(30)
READS SQL DATA
BEGIN

    DECLARE v_order_count INT DEFAULT 0;
    DECLARE v_delivery_count INT DEFAULT 0;
    DECLARE v_status VARCHAR(25);

    IF p_order_id IS NULL OR p_order_id = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'A valid Order ID is required';
    END IF;

    SELECT COUNT(*)
    INTO v_order_count
    FROM `order`
    WHERE Order_ID = p_order_id;

    IF v_order_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order does not exist';
    END IF;

    SELECT COUNT(*)
    INTO v_delivery_count
    FROM delivery
    WHERE Order_ID = p_order_id;

    IF v_delivery_count = 0 THEN
        RETURN 'No Delivery';
    END IF;

    SELECT Delivery_Status
    INTO v_status
    FROM delivery
    WHERE Order_ID = p_order_id;

    RETURN CASE v_status
        WHEN 'Unassigned' THEN 'Unassigned'
        WHEN 'Assigned' THEN 'Assigned'
        WHEN 'Picked_Up' THEN 'Picked Up'
        WHEN 'Out_for_Delivery' THEN 'Out for Delivery'
        WHEN 'Delivered' THEN 'Delivered'
        WHEN 'Failed' THEN 'Failed'
        ELSE 'Unknown Status'
    END;

END$$

DELIMITER ;


DROP TRIGGER IF EXISTS trg_review_validate;

DELIMITER $$

CREATE TRIGGER trg_review_validate
BEFORE INSERT ON review
FOR EACH ROW
BEGIN

    DECLARE v_customer_id BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_restaurant_id BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_order_status VARCHAR(30) DEFAULT NULL;
    DECLARE v_delivery_status VARCHAR(25) DEFAULT NULL;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
    BEGIN
        SET v_customer_id = NULL;
    END;

    SELECT o.Customer_ID,
           o.Restaurant_ID,
           o.Status,
           d.Delivery_Status

    INTO v_customer_id,
         v_restaurant_id,
         v_order_status,
         v_delivery_status

    FROM `order` o
    LEFT JOIN delivery d
        ON d.Order_ID = o.Order_ID

    WHERE o.Order_ID = NEW.Order_ID;

    IF v_customer_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Review rejected: order does not exist';
    END IF;

    IF NEW.Customer_ID <> v_customer_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Review customer does not match the order customer';
    END IF;

    IF NEW.Restaurant_ID <> v_restaurant_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Review restaurant does not match the order restaurant';
    END IF;

    IF NOT (v_order_status <=> 'Delivered')
       OR NOT (v_delivery_status <=> 'Delivered') THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Only a delivered order can be reviewed';

    END IF;

END$$

DELIMITER ;

INSERT INTO review
(Customer_ID, Restaurant_ID, Order_ID, Rating, Comment, Review_Date, Review_Status)
VALUES
(1, 1, 1, 5, 'Good food and delivery experience', '2026-12-10 13:00:00', 'Published');

DROP TRIGGER IF EXISTS trg_payment_status_audit;

DELIMITER $$

CREATE TRIGGER trg_payment_status_audit
AFTER UPDATE ON payment
FOR EACH ROW
BEGIN

    IF NOT (OLD.Status <=> NEW.Status) THEN

        INSERT INTO payment_status_audit
            (Payment_ID, Old_Status, New_Status)

        VALUES
            (NEW.Payment_ID, OLD.Status, NEW.Status);

    END IF;

END$$

DELIMITER ;

CALL sp_assign_delivery(3, 3);
CALL sp_update_delivery_status(3, 'Picked_Up');
CALL sp_update_delivery_status(3, 'Out_for_Delivery');
CALL sp_update_delivery_status(3, 'Delivered');

UPDATE payment
SET Status = 'Successful'
WHERE Payment_ID = 2;

USE mealmate;

SHOW TABLES;
SHOW PROCEDURE STATUS WHERE Db = 'mealmate';
SHOW FUNCTION STATUS WHERE Db = 'mealmate';
SHOW TRIGGERS FROM mealmate;

DESCRIBE customer;
DESCRIBE `order`;
DESCRIBE order_item;
DESCRIBE delivery;


SELECT o.Order_ID,
       c.First_Name,
       c.Last_Name,
       r.Restaurant_Name,
       o.Status
FROM `order` AS o
JOIN customer AS c
    ON c.Customer_ID = o.Customer_ID
JOIN restaurant AS r
    ON r.Restaurant_ID = o.Restaurant_ID;


SELECT o.Order_ID,
       cp.Coupon_Code,
       d.Delivery_Status
FROM `order` AS o
LEFT JOIN coupon AS cp
    ON cp.Coupon_ID = o.Coupon_ID
LEFT JOIN delivery AS d
    ON d.Order_ID = o.Order_ID;



SELECT o.Order_ID,
       oi.Menu_Item_ID,
       o.Restaurant_ID
FROM `order` o
JOIN order_item oi
    ON oi.Order_ID = o.Order_ID
JOIN menu_item mi
    ON mi.Menu_Item_ID = oi.Menu_Item_ID
JOIN menu_category mc
    ON mc.Category_ID = mi.Category_ID
WHERE mc.Restaurant_ID <> o.Restaurant_ID;



CALL sp_partner_workload_report();

CALL sp_restaurant_order_report();




SELECT Order_ID,
       Subtotal,
       Discount_Amount,
       Delivery_Fee,
       fn_order_amount_due(Order_ID) AS Amount_Due
FROM `order`
ORDER BY Order_ID;


SELECT Order_ID,
       Status AS Order_Status,
       fn_delivery_progress(Order_ID) AS Delivery_Progress
FROM `order`
ORDER BY Order_ID;


SELECT d.Delivery_ID,
       d.Partner_ID,
       d.Delivery_Status,
       dp.Availability_Status
FROM delivery d
LEFT JOIN delivery_partner dp
    ON dp.Partner_ID = d.Partner_ID
ORDER BY d.Delivery_ID;

SELECT Audit_ID,
       Payment_ID,
       Old_Status,
       New_Status,
       Changed_At
FROM payment_status_audit
ORDER BY Audit_ID;
