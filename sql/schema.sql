-- Staging-style tables for the demo.
--
-- No PRIMARY KEY or FOREIGN KEY constraints on purpose: these tables model a
-- landing zone where raw extracts arrive before validation. Constraints would
-- reject the bad rows on load, and the point of the toolkit is to find them.

DROP TABLE IF EXISTS customers;
CREATE TABLE customers (
    customer_id   INTEGER,
    first_name    VARCHAR(50),
    last_name     VARCHAR(50),
    email         VARCHAR(255),
    state         CHAR(2),
    zip           VARCHAR(10),
    created_date  DATE
);

DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
    order_id      INTEGER,
    customer_id   INTEGER,
    order_date    DATE,
    ship_date     DATE,
    status        VARCHAR(20),
    order_total   DECIMAL(12,2)
);

DROP TABLE IF EXISTS order_lines;
CREATE TABLE order_lines (
    line_id       INTEGER,
    order_id      INTEGER,
    sku           VARCHAR(20),
    quantity      INTEGER,
    unit_price    DECIMAL(12,2)
);

-- Extract from the upstream system, used to reconcile what we received.
DROP TABLE IF EXISTS orders_source;
CREATE TABLE orders_source (
    order_id      INTEGER,
    customer_id   INTEGER,
    order_date    DATE,
    ship_date     DATE,
    status        VARCHAR(20),
    order_total   DECIMAL(12,2)
);

-- Row counts recorded after each nightly load, used to spot volume drops.
DROP TABLE IF EXISTS load_history;
CREATE TABLE load_history (
    load_date     DATE,
    table_name    VARCHAR(50),
    row_count     INTEGER
);

-- Reference list of valid state codes for the validity checks.
DROP TABLE IF EXISTS ref_states;
CREATE TABLE ref_states (state_code CHAR(2));
INSERT INTO ref_states (state_code) VALUES
 ('AL'),('AK'),('AZ'),('AR'),('CA'),('CO'),('CT'),('DE'),('DC'),('FL'),('GA'),
 ('HI'),('ID'),('IL'),('IN'),('IA'),('KS'),('KY'),('LA'),('ME'),('MD'),('MA'),
 ('MI'),('MN'),('MS'),('MO'),('MT'),('NE'),('NV'),('NH'),('NJ'),('NM'),('NY'),
 ('NC'),('ND'),('OH'),('OK'),('OR'),('PA'),('RI'),('SC'),('SD'),('TN'),('TX'),
 ('UT'),('VT'),('VA'),('WA'),('WV'),('WI'),('WY');
