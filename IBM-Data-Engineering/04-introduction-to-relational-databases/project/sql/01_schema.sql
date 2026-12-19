-- Coffee shop sales database (PostgreSQL)
-- Final project, Introduction to Relational Databases (IBM / Coursera)
-- Normalized to 3NF; parent tables are created before child tables.

CREATE TABLE location (
    location_id   INT PRIMARY KEY,
    location_name VARCHAR(100) NOT NULL,
    address       VARCHAR(200) NOT NULL,
    city          VARCHAR(100) NOT NULL,
    state         VARCHAR(100) NOT NULL
);

CREATE TABLE staff (
    staff_id    INT PRIMARY KEY,
    staff_name  VARCHAR(100) NOT NULL,
    position    VARCHAR(100) NOT NULL,
    hire_date   DATE NOT NULL,
    location_id INT NOT NULL,
    CONSTRAINT fk_staff_location
        FOREIGN KEY (location_id) REFERENCES location(location_id)
);

CREATE TABLE product_type (
    product_type_id INT PRIMARY KEY,
    category        VARCHAR(100) NOT NULL,
    type_name       VARCHAR(100) NOT NULL
);

CREATE TABLE product (
    product_id      INT PRIMARY KEY,
    product_name    VARCHAR(150) NOT NULL,
    description     TEXT,
    price           DECIMAL(10,2) NOT NULL CHECK (price > 0),
    product_type_id INT NOT NULL,
    CONSTRAINT fk_product_type
        FOREIGN KEY (product_type_id) REFERENCES product_type(product_type_id)
);

CREATE TABLE sales_transaction (
    transaction_id        INT PRIMARY KEY,
    transaction_timestamp TIMESTAMP NOT NULL,
    staff_id              INT NOT NULL,
    location_id           INT NOT NULL,
    payment_method        VARCHAR(50) NOT NULL,
    total_amount          DECIMAL(10,2) NOT NULL CHECK (total_amount >= 0),
    CONSTRAINT fk_transaction_staff
        FOREIGN KEY (staff_id) REFERENCES staff(staff_id),
    CONSTRAINT fk_transaction_location
        FOREIGN KEY (location_id) REFERENCES location(location_id)
);

CREATE TABLE sales_detail (
    sales_detail_id INT PRIMARY KEY,
    transaction_id  INT NOT NULL,
    product_id      INT NOT NULL,
    quantity        INT NOT NULL CHECK (quantity > 0),
    unit_price      DECIMAL(10,2) NOT NULL CHECK (unit_price > 0),
    CONSTRAINT fk_sales_detail_transaction
        FOREIGN KEY (transaction_id) REFERENCES sales_transaction(transaction_id),
    CONSTRAINT fk_sales_detail_product
        FOREIGN KEY (product_id) REFERENCES product(product_id)
);
