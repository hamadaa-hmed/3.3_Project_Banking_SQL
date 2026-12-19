-- =====================================================================
-- BANKING ANALYTICS PRACTICE DATABASE
-- MySQL 8.0+ | MySQL Workbench
--
-- Creates the database, all dimensions/facts, relationships, and sample data.
-- Approximate volume:
--   locations 10,000 | customers 20,000 | accounts 30,000
--   cards 20,000 | loans 8,000 | transactions 100,000
--   card transactions 60,000 | loan installments (up to 480,000)
--
-- WARNING: This script DROPS and recreates banking_dw.
-- Back up any existing database with that name before running.
-- Run the entire script in MySQL Workbench (not one statement at a time).
-- Compatible with MySQL Workbench Safe Update Mode: employee UPDATE filters by PK.
-- =====================================================================

SET @OLD_FOREIGN_KEY_CHECKS = @@FOREIGN_KEY_CHECKS;
SET FOREIGN_KEY_CHECKS = 0;
DROP DATABASE IF EXISTS banking_dw;
CREATE DATABASE banking_dw CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE banking_dw;
SET FOREIGN_KEY_CHECKS = 1;

-- =====================================================================
-- 1. HELPER NUMBERS
-- Utility table used for fast set-based data generation.
-- It has a primary key but intentionally has no foreign key: it is not
-- a business entity and is not referenced by the banking model.
-- =====================================================================

CREATE TABLE helper_numbers (
    n INT NOT NULL,
    CONSTRAINT pk_helper_numbers PRIMARY KEY (n)
) ENGINE=InnoDB;

INSERT INTO helper_numbers (n)
SELECT 1
     + d0.d
     + d1.d * 10
     + d2.d * 100
     + d3.d * 1000
     + d4.d * 10000
FROM
 (SELECT 0 d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
  UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d0
CROSS JOIN
 (SELECT 0 d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
  UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d1
CROSS JOIN
 (SELECT 0 d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
  UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d2
CROSS JOIN
 (SELECT 0 d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
  UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d3
CROSS JOIN
 (SELECT 0 d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4
  UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d4;

-- =====================================================================
-- 2. DIMENSION TABLES
-- =====================================================================

CREATE TABLE dim_date (
    date_key INT NOT NULL,
    full_date DATE NOT NULL,
    day_number TINYINT NOT NULL,
    day_name VARCHAR(12) NOT NULL,
    week_number TINYINT NOT NULL,
    month_number TINYINT NOT NULL,
    month_name VARCHAR(12) NOT NULL,
    quarter_number TINYINT NOT NULL,
    year_number SMALLINT NOT NULL,
    is_weekend BOOLEAN NOT NULL,
    CONSTRAINT pk_dim_date PRIMARY KEY (date_key),
    CONSTRAINT uq_dim_date_full_date UNIQUE (full_date)
) ENGINE=InnoDB;

CREATE TABLE dim_location (
    location_key INT NOT NULL AUTO_INCREMENT,
    country VARCHAR(50) NOT NULL,
    state_region VARCHAR(80) NOT NULL,
    city VARCHAR(80) NOT NULL,
    postal_code VARCHAR(15) NOT NULL,
    latitude DECIMAL(9,6),
    longitude DECIMAL(9,6),
    CONSTRAINT pk_dim_location PRIMARY KEY (location_key)
) ENGINE=InnoDB;

CREATE TABLE dim_branch (
    branch_key INT NOT NULL AUTO_INCREMENT,
    branch_code VARCHAR(20) NOT NULL,
    branch_name VARCHAR(100) NOT NULL,
    region VARCHAR(40) NOT NULL,
    branch_type VARCHAR(30) NOT NULL,
    opening_date DATE NOT NULL,
    manager_name VARCHAR(100) NOT NULL,
    employee_count INT NOT NULL,
    location_key INT NOT NULL,
    CONSTRAINT pk_dim_branch PRIMARY KEY (branch_key),
    CONSTRAINT uq_dim_branch_code UNIQUE (branch_code),
    CONSTRAINT fk_branch_location FOREIGN KEY (location_key)
        REFERENCES dim_location(location_key)
) ENGINE=InnoDB;

CREATE TABLE dim_customer (
    customer_key BIGINT NOT NULL AUTO_INCREMENT,
    customer_id VARCHAR(25) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    gender VARCHAR(15),
    date_of_birth DATE,
    marital_status VARCHAR(20),
    nationality VARCHAR(50),
    occupation VARCHAR(80),
    annual_income DECIMAL(15,2),
    credit_score INT,
    risk_segment VARCHAR(30),
    customer_since DATE NOT NULL,
    email VARCHAR(120) NOT NULL,
    phone VARCHAR(30),
    location_key INT NOT NULL,
    is_vip BOOLEAN NOT NULL DEFAULT FALSE,
    customer_status VARCHAR(20) NOT NULL,
    CONSTRAINT pk_dim_customer PRIMARY KEY (customer_key),
    CONSTRAINT uq_dim_customer_id UNIQUE (customer_id),
    CONSTRAINT uq_dim_customer_email UNIQUE (email),
    CONSTRAINT fk_customer_location FOREIGN KEY (location_key)
        REFERENCES dim_location(location_key),
    CONSTRAINT chk_customer_credit_score CHECK (credit_score IS NULL OR credit_score BETWEEN 300 AND 850)
) ENGINE=InnoDB;

CREATE TABLE dim_employee (
    employee_key BIGINT NOT NULL AUTO_INCREMENT,
    employee_id VARCHAR(25) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    job_title VARCHAR(80) NOT NULL,
    department VARCHAR(60) NOT NULL,
    branch_key INT NOT NULL,
    salary DECIMAL(12,2) NOT NULL,
    hire_date DATE NOT NULL,
    performance_score DECIMAL(4,2),
    manager_employee_key BIGINT NULL,
    employment_status VARCHAR(20) NOT NULL,
    CONSTRAINT pk_dim_employee PRIMARY KEY (employee_key),
    CONSTRAINT uq_dim_employee_id UNIQUE (employee_id),
    CONSTRAINT fk_employee_branch FOREIGN KEY (branch_key)
        REFERENCES dim_branch(branch_key),
    CONSTRAINT fk_employee_manager FOREIGN KEY (manager_employee_key)
        REFERENCES dim_employee(employee_key)
) ENGINE=InnoDB;

CREATE TABLE dim_account (
    account_key BIGINT NOT NULL AUTO_INCREMENT,
    account_number VARCHAR(30) NOT NULL,
    customer_key BIGINT NOT NULL,
    branch_key INT NOT NULL,
    account_type VARCHAR(30) NOT NULL,
    currency_code CHAR(3) NOT NULL,
    opening_date DATE NOT NULL,
    account_status VARCHAR(20) NOT NULL,
    overdraft_limit DECIMAL(15,2) NOT NULL DEFAULT 0,
    interest_rate DECIMAL(6,3) NOT NULL DEFAULT 0,
    current_balance DECIMAL(18,2) NOT NULL DEFAULT 0,
    iban VARCHAR(40),
    swift_code VARCHAR(15),
    CONSTRAINT pk_dim_account PRIMARY KEY (account_key),
    CONSTRAINT uq_dim_account_number UNIQUE (account_number),
    CONSTRAINT fk_account_customer FOREIGN KEY (customer_key)
        REFERENCES dim_customer(customer_key),
    CONSTRAINT fk_account_branch FOREIGN KEY (branch_key)
        REFERENCES dim_branch(branch_key)
) ENGINE=InnoDB;

CREATE TABLE dim_channel (
    channel_key INT NOT NULL AUTO_INCREMENT,
    channel_name VARCHAR(50) NOT NULL,
    digital_flag BOOLEAN NOT NULL,
    channel_group VARCHAR(40) NOT NULL,
    CONSTRAINT pk_dim_channel PRIMARY KEY (channel_key),
    CONSTRAINT uq_dim_channel_name UNIQUE (channel_name)
) ENGINE=InnoDB;

CREATE TABLE dim_transaction_type (
    transaction_type_key INT NOT NULL AUTO_INCREMENT,
    transaction_type VARCHAR(50) NOT NULL,
    category VARCHAR(50) NOT NULL,
    debit_credit_flag VARCHAR(10) NOT NULL,
    description_text VARCHAR(255),
    CONSTRAINT pk_dim_transaction_type PRIMARY KEY (transaction_type_key),
    CONSTRAINT uq_dim_transaction_type UNIQUE (transaction_type)
) ENGINE=InnoDB;

CREATE TABLE dim_card (
    card_key BIGINT NOT NULL AUTO_INCREMENT,
    card_number_masked VARCHAR(30) NOT NULL,
    account_key BIGINT NOT NULL,
    card_type VARCHAR(30) NOT NULL,
    network VARCHAR(20) NOT NULL,
    issue_date DATE NOT NULL,
    expiry_date DATE NOT NULL,
    card_limit_amount DECIMAL(18,2) NOT NULL,
    annual_fee DECIMAL(10,2) NOT NULL,
    rewards_program VARCHAR(50),
    card_status VARCHAR(20) NOT NULL,
    CONSTRAINT pk_dim_card PRIMARY KEY (card_key),
    CONSTRAINT fk_card_account FOREIGN KEY (account_key)
        REFERENCES dim_account(account_key)
) ENGINE=InnoDB;

CREATE TABLE dim_loan (
    loan_key BIGINT NOT NULL AUTO_INCREMENT,
    loan_number VARCHAR(30) NOT NULL,
    customer_key BIGINT NOT NULL,
    account_key BIGINT NOT NULL,
    branch_key INT NOT NULL,
    loan_type VARCHAR(40) NOT NULL,
    principal_amount DECIMAL(18,2) NOT NULL,
    interest_rate DECIMAL(6,3) NOT NULL,
    loan_term_months SMALLINT NOT NULL,
    start_date DATE NOT NULL,
    maturity_date DATE NOT NULL,
    monthly_installment DECIMAL(18,2) NOT NULL,
    collateral_type VARCHAR(40),
    loan_status VARCHAR(25) NOT NULL,
    delinquency_days INT NOT NULL DEFAULT 0,
    CONSTRAINT pk_dim_loan PRIMARY KEY (loan_key),
    CONSTRAINT uq_dim_loan_number UNIQUE (loan_number),
    CONSTRAINT fk_loan_customer FOREIGN KEY (customer_key)
        REFERENCES dim_customer(customer_key),
    CONSTRAINT fk_loan_account FOREIGN KEY (account_key)
        REFERENCES dim_account(account_key),
    CONSTRAINT fk_loan_branch FOREIGN KEY (branch_key)
        REFERENCES dim_branch(branch_key)
) ENGINE=InnoDB;

-- =====================================================================
-- 3. FACT TABLES
-- =====================================================================

CREATE TABLE fact_transactions (
    transaction_key BIGINT NOT NULL AUTO_INCREMENT,
    transaction_reference VARCHAR(40) NOT NULL,
    date_key INT NOT NULL,
    customer_key BIGINT NOT NULL,
    account_key BIGINT NOT NULL,
    branch_key INT NOT NULL,
    channel_key INT NOT NULL,
    transaction_type_key INT NOT NULL,
    location_key INT NOT NULL,
    transaction_timestamp DATETIME NOT NULL,
    amount DECIMAL(18,2) NOT NULL,
    balance_after_transaction DECIMAL(18,2) NOT NULL,
    transaction_status VARCHAR(20) NOT NULL,
    fraud_flag BOOLEAN NOT NULL DEFAULT FALSE,
    device_id VARCHAR(50),
    ip_address VARCHAR(45),
    merchant_name VARCHAR(100),
    merchant_category VARCHAR(80),
    CONSTRAINT pk_fact_transactions PRIMARY KEY (transaction_key),
    CONSTRAINT uq_fact_transaction_reference UNIQUE (transaction_reference),
    CONSTRAINT fk_txn_date FOREIGN KEY (date_key) REFERENCES dim_date(date_key),
    CONSTRAINT fk_txn_customer FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key),
    CONSTRAINT fk_txn_account FOREIGN KEY (account_key) REFERENCES dim_account(account_key),
    CONSTRAINT fk_txn_branch FOREIGN KEY (branch_key) REFERENCES dim_branch(branch_key),
    CONSTRAINT fk_txn_channel FOREIGN KEY (channel_key) REFERENCES dim_channel(channel_key),
    CONSTRAINT fk_txn_type FOREIGN KEY (transaction_type_key) REFERENCES dim_transaction_type(transaction_type_key),
    CONSTRAINT fk_txn_location FOREIGN KEY (location_key) REFERENCES dim_location(location_key),
    INDEX idx_txn_customer (customer_key),
    INDEX idx_txn_account_date (account_key, date_key),
    INDEX idx_txn_date (date_key),
    INDEX idx_txn_fraud (fraud_flag)
) ENGINE=InnoDB;

CREATE TABLE fact_card_transactions (
    card_transaction_key BIGINT NOT NULL AUTO_INCREMENT,
    card_key BIGINT NOT NULL,
    account_key BIGINT NOT NULL,
    customer_key BIGINT NOT NULL,
    date_key INT NOT NULL,
    channel_key INT NOT NULL,
    merchant_name VARCHAR(100) NOT NULL,
    merchant_category VARCHAR(80) NOT NULL,
    transaction_amount DECIMAL(18,2) NOT NULL,
    currency_code CHAR(3) NOT NULL,
    authorization_code VARCHAR(30) NOT NULL,
    card_present_flag BOOLEAN NOT NULL,
    international_flag BOOLEAN NOT NULL,
    fraud_flag BOOLEAN NOT NULL DEFAULT FALSE,
    transaction_status VARCHAR(20) NOT NULL,
    transaction_timestamp DATETIME NOT NULL,
    CONSTRAINT pk_fact_card_transactions PRIMARY KEY (card_transaction_key),
    CONSTRAINT fk_cardtxn_card FOREIGN KEY (card_key) REFERENCES dim_card(card_key),
    CONSTRAINT fk_cardtxn_account FOREIGN KEY (account_key) REFERENCES dim_account(account_key),
    CONSTRAINT fk_cardtxn_customer FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key),
    CONSTRAINT fk_cardtxn_date FOREIGN KEY (date_key) REFERENCES dim_date(date_key),
    CONSTRAINT fk_cardtxn_channel FOREIGN KEY (channel_key) REFERENCES dim_channel(channel_key),
    INDEX idx_cardtxn_customer_date (customer_key, date_key),
    INDEX idx_cardtxn_fraud (fraud_flag)
) ENGINE=InnoDB;

CREATE TABLE fact_loan_installments (
    installment_key BIGINT NOT NULL AUTO_INCREMENT,
    loan_key BIGINT NOT NULL,
    customer_key BIGINT NOT NULL,
    account_key BIGINT NOT NULL,
    installment_number SMALLINT NOT NULL,
    due_date DATE NOT NULL,
    date_key INT NOT NULL,
    installment_amount DECIMAL(18,2) NOT NULL,
    principal_component DECIMAL(18,2) NOT NULL,
    interest_component DECIMAL(18,2) NOT NULL,
    installment_status VARCHAR(20) NOT NULL,
    CONSTRAINT pk_fact_loan_installments PRIMARY KEY (installment_key),
    CONSTRAINT uq_loan_installment UNIQUE (loan_key, installment_number),
    CONSTRAINT fk_installment_loan FOREIGN KEY (loan_key) REFERENCES dim_loan(loan_key),
    CONSTRAINT fk_installment_customer FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key),
    CONSTRAINT fk_installment_account FOREIGN KEY (account_key) REFERENCES dim_account(account_key),
    CONSTRAINT fk_installment_date FOREIGN KEY (date_key) REFERENCES dim_date(date_key),
    INDEX idx_installment_due_date (due_date),
    INDEX idx_installment_loan (loan_key)
) ENGINE=InnoDB;

CREATE TABLE fact_loan_payments (
    payment_key BIGINT NOT NULL AUTO_INCREMENT,
    installment_key BIGINT NOT NULL,
    loan_key BIGINT NOT NULL,
    customer_key BIGINT NOT NULL,
    account_key BIGINT NOT NULL,
    date_key INT NOT NULL,
    payment_date DATE NOT NULL,
    payment_amount DECIMAL(18,2) NOT NULL,
    principal_component DECIMAL(18,2) NOT NULL,
    interest_component DECIMAL(18,2) NOT NULL,
    overdue_flag BOOLEAN NOT NULL,
    payment_status VARCHAR(20) NOT NULL,
    CONSTRAINT pk_fact_loan_payments PRIMARY KEY (payment_key),
    CONSTRAINT uq_payment_installment UNIQUE (installment_key),
    CONSTRAINT fk_payment_installment FOREIGN KEY (installment_key)
        REFERENCES fact_loan_installments(installment_key),
    CONSTRAINT fk_payment_loan FOREIGN KEY (loan_key) REFERENCES dim_loan(loan_key),
    CONSTRAINT fk_payment_customer FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key),
    CONSTRAINT fk_payment_account FOREIGN KEY (account_key) REFERENCES dim_account(account_key),
    CONSTRAINT fk_payment_date FOREIGN KEY (date_key) REFERENCES dim_date(date_key),
    INDEX idx_payment_loan_date (loan_key, date_key)
) ENGINE=InnoDB;

CREATE TABLE fact_customer_activity (
    activity_key BIGINT NOT NULL AUTO_INCREMENT,
    customer_key BIGINT NOT NULL,
    date_key INT NOT NULL,
    channel_key INT NOT NULL,
    login_count INT NOT NULL,
    transfer_count INT NOT NULL,
    bill_payment_count INT NOT NULL,
    failed_login_attempts INT NOT NULL,
    mobile_app_minutes INT NOT NULL,
    CONSTRAINT pk_fact_customer_activity PRIMARY KEY (activity_key),
    CONSTRAINT fk_activity_customer FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key),
    CONSTRAINT fk_activity_date FOREIGN KEY (date_key) REFERENCES dim_date(date_key),
    CONSTRAINT fk_activity_channel FOREIGN KEY (channel_key) REFERENCES dim_channel(channel_key),
    INDEX idx_activity_customer_date (customer_key, date_key)
) ENGINE=InnoDB;

CREATE TABLE fact_account_balances (
    balance_snapshot_key BIGINT NOT NULL AUTO_INCREMENT,
    account_key BIGINT NOT NULL,
    customer_key BIGINT NOT NULL,
    date_key INT NOT NULL,
    opening_balance DECIMAL(18,2) NOT NULL,
    closing_balance DECIMAL(18,2) NOT NULL,
    available_balance DECIMAL(18,2) NOT NULL,
    hold_amount DECIMAL(18,2) NOT NULL,
    CONSTRAINT pk_fact_account_balances PRIMARY KEY (balance_snapshot_key),
    CONSTRAINT uq_account_balance_snapshot UNIQUE (account_key, date_key),
    CONSTRAINT fk_balance_account FOREIGN KEY (account_key) REFERENCES dim_account(account_key),
    CONSTRAINT fk_balance_customer FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key),
    CONSTRAINT fk_balance_date FOREIGN KEY (date_key) REFERENCES dim_date(date_key)
) ENGINE=InnoDB;

-- =====================================================================
-- 4. POPULATE DIMENSIONS
-- =====================================================================

-- Date dimension: 2019-01-01 through 2035-12-31
INSERT INTO dim_date
(date_key, full_date, day_number, day_name, week_number, month_number,
 month_name, quarter_number, year_number, is_weekend)
SELECT
    CAST(DATE_FORMAT(DATE_ADD('2019-01-01', INTERVAL (n-1) DAY), '%Y%m%d') AS UNSIGNED),
    DATE_ADD('2019-01-01', INTERVAL (n-1) DAY),
    DAY(DATE_ADD('2019-01-01', INTERVAL (n-1) DAY)),
    DAYNAME(DATE_ADD('2019-01-01', INTERVAL (n-1) DAY)),
    WEEK(DATE_ADD('2019-01-01', INTERVAL (n-1) DAY), 3),
    MONTH(DATE_ADD('2019-01-01', INTERVAL (n-1) DAY)),
    MONTHNAME(DATE_ADD('2019-01-01', INTERVAL (n-1) DAY)),
    QUARTER(DATE_ADD('2019-01-01', INTERVAL (n-1) DAY)),
    YEAR(DATE_ADD('2019-01-01', INTERVAL (n-1) DAY)),
    DAYOFWEEK(DATE_ADD('2019-01-01', INTERVAL (n-1) DAY)) IN (1,7)
FROM helper_numbers
WHERE n <= DATEDIFF('2036-01-01', '2019-01-01');

-- Locations: 10,000
INSERT INTO dim_location
(country, state_region, city, postal_code, latitude, longitude)
SELECT
    'USA',
    ELT(1 + MOD(n-1, 10), 'California','Texas','Florida','New York','Illinois',
        'Georgia','Arizona','Colorado','Washington','Nevada'),
    ELT(1 + MOD(n*7, 12), 'Los Angeles','Houston','Miami','Chicago','Dallas',
        'Atlanta','Phoenix','Denver','Seattle','Las Vegas','Austin','Orlando'),
    LPAD(10000 + MOD(n*37, 89999), 5, '0'),
    ROUND(25 + MOD(n*13, 2400)/100, 6),
    ROUND(-125 + MOD(n*17, 5800)/100, 6)
FROM helper_numbers
WHERE n <= 10000;

-- Branches: 100
INSERT INTO dim_branch
(branch_code, branch_name, region, branch_type, opening_date,
 manager_name, employee_count, location_key)
SELECT
    CONCAT('BR', LPAD(n, 4, '0')),
    CONCAT('Bank Branch ', LPAD(n, 3, '0')),
    ELT(1 + MOD(n-1, 4), 'North','South','East','West'),
    ELT(1 + MOD(n-1, 3), 'Retail','Corporate','Hybrid'),
    DATE_SUB(CURDATE(), INTERVAL MOD(n*31, 5000) DAY),
    CONCAT('Manager ', LPAD(n, 3, '0')),
    15 + MOD(n*11, 86),
    n
FROM helper_numbers WHERE n <= 100;

-- Customers: 20,000
INSERT INTO dim_customer
(customer_id, first_name, last_name, gender, date_of_birth, marital_status,
 nationality, occupation, annual_income, credit_score, risk_segment,
 customer_since, email, phone, location_key, is_vip, customer_status)
SELECT
    CONCAT('CUST', LPAD(n, 8, '0')),
    ELT(1 + MOD(n*3, 12), 'James','John','Michael','Sarah','Emily','David',
        'Sophia','Daniel','Olivia','Robert','Emma','William'),
    ELT(1 + MOD(n*7, 12), 'Smith','Johnson','Brown','Williams','Jones','Miller',
        'Davis','Wilson','Taylor','Moore','Anderson','Thomas'),
    ELT(1 + MOD(n, 3), 'Male','Female','Other'),
    DATE_SUB(CURDATE(), INTERVAL (6570 + MOD(n*19, 20000)) DAY),
    ELT(1 + MOD(n, 4), 'Single','Married','Divorced','Widowed'),
    'American',
    ELT(1 + MOD(n*5, 10), 'Engineer','Teacher','Doctor','Lawyer','Analyst',
        'Developer','Manager','Consultant','Accountant','Designer'),
    ROUND(28000 + MOD(n*7919, 220000) + MOD(n*13, 100), 2),
    300 + MOD(n*37, 551),
    CASE
      WHEN 300 + MOD(n*37, 551) >= 750 THEN 'Low Risk'
      WHEN 300 + MOD(n*37, 551) >= 650 THEN 'Medium Risk'
      WHEN 300 + MOD(n*37, 551) >= 550 THEN 'High Risk'
      ELSE 'Very High Risk'
    END,
    DATE_SUB(CURDATE(), INTERVAL MOD(n*23, 5000) DAY),
    CONCAT('customer', n, '@examplebank.test'),
    CONCAT('+1', LPAD(2000000000 + MOD(n*7919, 7999999999), 10, '0')),
    1 + MOD(n*13, 10000),
    MOD(n, 25) = 0,
    ELT(1 + MOD(n, 10), 'Active','Active','Active','Active','Active',
        'Active','Dormant','Dormant','Closed','Active')
FROM helper_numbers WHERE n <= 20000;

-- Employees: 1,000
INSERT INTO dim_employee
(employee_id, first_name, last_name, job_title, department, branch_key,
 salary, hire_date, performance_score, manager_employee_key, employment_status)
SELECT
    CONCAT('EMP', LPAD(n, 6, '0')),
    ELT(1 + MOD(n*3, 8), 'Alex','Jordan','Taylor','Morgan','Casey','Riley','Jamie','Cameron'),
    ELT(1 + MOD(n*5, 8), 'Smith','Brown','Davis','Wilson','Taylor','Moore','Clark','Hall'),
    ELT(1 + MOD(n, 6), 'Teller','Relationship Manager','Loan Officer',
        'Branch Manager','Analyst','Operations Specialist'),
    ELT(1 + MOD(n*3, 5), 'Retail Banking','Loans','Operations','Risk','Analytics'),
    1 + MOD(n*7, 100),
    ROUND(32000 + MOD(n*1871, 85000), 2),
    DATE_SUB(CURDATE(), INTERVAL MOD(n*17, 4000) DAY),
    ROUND(2.5 + MOD(n*13, 251)/100, 2),
    NULL,
    ELT(1 + MOD(n, 20), 'Active','Active','Active','Active','Active','Active',
        'Active','Active','Active','Active','Active','Active','Active','Active',
        'Active','Active','Active','Active','On Leave','Inactive')
FROM helper_numbers WHERE n <= 1000;

-- Assign managers only after all employees exist.
-- employee_key is the PRIMARY KEY; the range predicate satisfies
-- MySQL Workbench Safe Update Mode (SQL Error 1175).
UPDATE dim_employee
SET manager_employee_key = 1 + MOD(employee_key - 101, 100)
WHERE employee_key BETWEEN 101 AND 1000;

-- Accounts: 30,000. Every customer has at least one account.
INSERT INTO dim_account
(account_number, customer_key, branch_key, account_type, currency_code,
 opening_date, account_status, overdraft_limit, interest_rate, current_balance,
 iban, swift_code)
SELECT
    CONCAT('AC', LPAD(n, 12, '0')),
    1 + MOD(n-1, 20000),
    1 + MOD(n*17, 100),
    ELT(1 + MOD(n, 4), 'Savings','Checking','Business','Premium'),
    'USD',
    DATE_SUB(CURDATE(), INTERVAL MOD(n*29, 3500) DAY),
    ELT(1 + MOD(n, 10), 'Active','Active','Active','Active','Active',
        'Active','Dormant','Closed','Active','Active'),
    CASE WHEN MOD(n, 4) = 0 THEN 5000 ELSE 0 END,
    ROUND(0.25 + MOD(n*11, 450)/100, 3),
    ROUND(250 + MOD(n*7919, 250000) + MOD(n*17, 100)/100, 2),
    CONCAT('US', LPAD(1000000000000000 + n, 16, '0')),
    'EXBKUS33'
FROM helper_numbers WHERE n <= 30000;

-- Channels
INSERT INTO dim_channel (channel_name, digital_flag, channel_group) VALUES
('ATM', 0, 'Physical'),
('Branch Teller', 0, 'Physical'),
('Mobile Banking', 1, 'Digital'),
('Internet Banking', 1, 'Digital'),
('POS Terminal', 0, 'Card'),
('Call Center', 0, 'Support'),
('SWIFT', 1, 'International');

-- Transaction types
INSERT INTO dim_transaction_type
(transaction_type, category, debit_credit_flag, description_text) VALUES
('Cash Withdrawal','Withdrawal','Debit','Cash withdrawal from ATM or branch'),
('Cash Deposit','Deposit','Credit','Cash deposit to account'),
('Fund Transfer','Transfer','Debit','Transfer to another account'),
('Salary Credit','Income','Credit','Salary or payroll credit'),
('Utility Payment','Bills','Debit','Utility bill payment'),
('Card Purchase','Card','Debit','Purchase using payment card'),
('Loan Payment','Loan','Debit','Loan installment payment'),
('Interest Credit','Interest','Credit','Interest credited to account'),
('Fee Charge','Fees','Debit','Bank service fee'),
('Refund','Refund','Credit','Merchant or service refund');

-- Cards: 20,000, linked to existing accounts
INSERT INTO dim_card
(card_number_masked, account_key, card_type, network, issue_date, expiry_date,
 card_limit_amount, annual_fee, rewards_program, card_status)
SELECT
    CONCAT('****-****-****-', LPAD(MOD(n*7919, 10000), 4, '0')),
    1 + MOD(n*7, 30000),
    ELT(1 + MOD(n, 4), 'Debit','Credit','Prepaid','Business'),
    ELT(1 + MOD(n*3, 3), 'Visa','Mastercard','American Express'),
    DATE_SUB(CURDATE(), INTERVAL MOD(n*13, 1800) DAY),
    DATE_ADD(CURDATE(), INTERVAL (365 + MOD(n*11, 1000)) DAY),
    ROUND(1000 + MOD(n*97, 49000), 2),
    ROUND(MOD(n*17, 500), 2),
    ELT(1 + MOD(n, 3), 'Basic Rewards','Cashback','Travel Rewards'),
    ELT(1 + MOD(n, 10), 'Active','Active','Active','Active','Active',
        'Active','Blocked','Active','Expired','Active')
FROM helper_numbers WHERE n <= 20000;

-- Loans: 8,000. Loan account belongs to the same customer.
INSERT INTO dim_loan
(loan_number, customer_key, account_key, branch_key, loan_type, principal_amount,
 interest_rate, loan_term_months, start_date, maturity_date, monthly_installment,
 collateral_type, loan_status, delinquency_days)
SELECT
    CONCAT('LN', LPAD(n, 10, '0')),
    1 + MOD(n-1, 20000),
    1 + MOD(n-1, 20000),
    a.branch_key,
    ELT(1 + MOD(n, 5), 'Mortgage','Personal','Auto','Business','Education'),
    ROUND(5000 + MOD(n*7919, 495000), 2),
    ROUND(2.5 + MOD(n*13, 950)/100, 3),
    ELT(1 + MOD(n, 4), 12,24,36,60),
    DATE_SUB(CURDATE(), INTERVAL (MOD(n*7, 1500) + 30) DAY),
    DATE_ADD(
      DATE_SUB(CURDATE(), INTERVAL (MOD(n*7, 1500) + 30) DAY),
      INTERVAL ELT(1 + MOD(n, 4), 12,24,36,60) MONTH
    ),
    ROUND((5000 + MOD(n*7919, 495000)) /
      ELT(1 + MOD(n, 4), 12,24,36,60)
      * (1 + (2.5 + MOD(n*13, 950)/100)/1200), 2),
    ELT(1 + MOD(n, 4), 'Property','Vehicle','Cash','None'),
    ELT(1 + MOD(n, 10), 'Active','Active','Active','Active',
        'Closed','Active','Restructured','Active','Defaulted','Active'),
    CASE WHEN MOD(n, 10) = 0 THEN MOD(n*3, 180) ELSE 0 END
FROM helper_numbers h
JOIN dim_account a ON a.account_key = 1 + MOD(h.n-1, 20000)
WHERE h.n <= 8000;

-- =====================================================================
-- 5. POPULATE FACT TABLES
-- =====================================================================

-- Account transactions: 100,000 rows, all foreign keys selected from actual parent rows.
INSERT INTO fact_transactions
(transaction_reference, date_key, customer_key, account_key, branch_key,
 channel_key, transaction_type_key, location_key, transaction_timestamp,
 amount, balance_after_transaction, transaction_status, fraud_flag,
 device_id, ip_address, merchant_name, merchant_category)
SELECT
    CONCAT('TXN', LPAD(h.n, 12, '0')),
    CAST(DATE_FORMAT(txn_dt.txn_date, '%Y%m%d') AS UNSIGNED),
    a.customer_key,
    a.account_key,
    a.branch_key,
    1 + MOD(h.n*7, 7),
    1 + MOD(h.n*13, 10),
    b.location_key,
    TIMESTAMP(txn_dt.txn_date, MAKETIME(MOD(h.n*7,24), MOD(h.n*11,60), MOD(h.n*17,60))),
    ROUND(5 + MOD(h.n*7919, 25000) + MOD(h.n*13,100)/100, 2),
    ROUND(a.current_balance + MOD(h.n*31, 10000) - 5000, 2),
    ELT(1 + MOD(h.n, 20), 'Completed','Completed','Completed','Completed',
        'Completed','Completed','Completed','Completed','Pending','Failed',
        'Completed','Completed','Completed','Completed','Completed',
        'Completed','Completed','Completed','Completed','Completed'),
    MOD(h.n, 200) = 0,
    CONCAT('DEVICE-', LPAD(MOD(h.n*31, 50000), 6, '0')),
    CONCAT(MOD(h.n*13, 255), '.', MOD(h.n*17,255), '.', MOD(h.n*19,255), '.', 1 + MOD(h.n*23,254)),
    ELT(1 + MOD(h.n, 8), 'Amazon','Walmart','Target','Shell','Uber','Apple','Costco','Local Grocery'),
    ELT(1 + MOD(h.n*3, 8), 'Retail','Fuel','Travel','Technology','Food','Healthcare','Utilities','Grocery')
FROM helper_numbers h
JOIN dim_account a ON a.account_key = 1 + MOD(h.n-1, 30000)
JOIN dim_branch b ON b.branch_key = a.branch_key
JOIN dim_date d ON d.full_date = DATE_SUB(CURDATE(), INTERVAL MOD(h.n*7, 1000) DAY)
JOIN (SELECT n, DATE_SUB(CURDATE(), INTERVAL MOD(n*7, 1000) DAY) AS txn_date
      FROM helper_numbers WHERE n <= 100000) txn_dt ON txn_dt.n = h.n
WHERE h.n <= 100000;

-- Card transactions: 60,000 rows; card/account/customer relationships are inherited by joins.
INSERT INTO fact_card_transactions
(card_key, account_key, customer_key, date_key, channel_key, merchant_name,
 merchant_category, transaction_amount, currency_code, authorization_code,
 card_present_flag, international_flag, fraud_flag, transaction_status, transaction_timestamp)
SELECT
    cd.card_key,
    cd.account_key,
    ac.customer_key,
    CAST(DATE_FORMAT(dt.txn_date, '%Y%m%d') AS UNSIGNED),
    1 + MOD(h.n*5, 7),
    ELT(1 + MOD(h.n, 7), 'Amazon','Netflix','Booking.com','Uber','Starbucks','Walmart','Apple'),
    ELT(1 + MOD(h.n*3, 7), 'Retail','Entertainment','Travel','Food','Transport','Technology','Grocery'),
    ROUND(3 + MOD(h.n*97, 3500) + MOD(h.n*7,100)/100, 2),
    'USD',
    CONCAT('AUTH', LPAD(h.n, 10, '0')),
    MOD(h.n, 5) <> 0,
    MOD(h.n, 10) = 0,
    MOD(h.n, 250) = 0,
    ELT(1 + MOD(h.n, 20), 'Approved','Approved','Approved','Approved',
        'Approved','Approved','Approved','Approved','Approved','Declined',
        'Approved','Approved','Approved','Approved','Approved',
        'Approved','Approved','Approved','Approved','Pending'),
    TIMESTAMP(dt.txn_date, MAKETIME(MOD(h.n*3,24), MOD(h.n*13,60), MOD(h.n*19,60)))
FROM helper_numbers h
JOIN dim_card cd ON cd.card_key = 1 + MOD(h.n-1, 20000)
JOIN dim_account ac ON ac.account_key = cd.account_key
JOIN (SELECT n, DATE_SUB(CURDATE(), INTERVAL MOD(n*11, 1000) DAY) AS txn_date
      FROM helper_numbers WHERE n <= 60000) dt ON dt.n = h.n
JOIN dim_date dd ON dd.full_date = dt.txn_date
WHERE h.n <= 60000;

-- Loan installments: one row per scheduled monthly installment for each loan.
INSERT INTO fact_loan_installments
(loan_key, customer_key, account_key, installment_number, due_date, date_key,
 installment_amount, principal_component, interest_component, installment_status)
SELECT
    l.loan_key,
    l.customer_key,
    l.account_key,
    seq.n,
    DATE_ADD(l.start_date, INTERVAL seq.n MONTH),
    CAST(DATE_FORMAT(DATE_ADD(l.start_date, INTERVAL seq.n MONTH), '%Y%m%d') AS UNSIGNED),
    l.monthly_installment,
    ROUND(l.monthly_installment * 0.82, 2),
    ROUND(l.monthly_installment * 0.18, 2),
    CASE
      WHEN DATE_ADD(l.start_date, INTERVAL seq.n MONTH) > CURDATE() THEN 'Scheduled'
      WHEN MOD(l.loan_key + seq.n, 9) = 0 THEN 'Overdue'
      WHEN MOD(l.loan_key + seq.n, 7) = 0 THEN 'Due'
      ELSE 'Paid'
    END
FROM dim_loan l
JOIN helper_numbers seq ON seq.n <= l.loan_term_months
JOIN dim_date d ON d.full_date = DATE_ADD(l.start_date, INTERVAL seq.n MONTH);

-- Loan payments: sample of installments due by today, one payment per installment.
INSERT INTO fact_loan_payments
(installment_key, loan_key, customer_key, account_key, date_key, payment_date,
 payment_amount, principal_component, interest_component, overdue_flag, payment_status)
SELECT
    i.installment_key,
    i.loan_key,
    i.customer_key,
    i.account_key,
    CAST(DATE_FORMAT(
      DATE_ADD(i.due_date, INTERVAL MOD(i.installment_key, 8) DAY), '%Y%m%d'
    ) AS UNSIGNED),
    DATE_ADD(i.due_date, INTERVAL MOD(i.installment_key, 8) DAY),
    i.installment_amount,
    i.principal_component,
    i.interest_component,
    MOD(i.loan_key + i.installment_number, 9) = 0,
    CASE WHEN MOD(i.loan_key + i.installment_number, 9) = 0
         THEN 'Late' ELSE 'On Time' END
FROM fact_loan_installments i
JOIN dim_date d
  ON d.full_date = DATE_ADD(i.due_date, INTERVAL MOD(i.installment_key, 8) DAY)
WHERE i.due_date <= DATE_SUB(CURDATE(), INTERVAL MOD(i.installment_key, 8) DAY)
  AND MOD(i.installment_key, 5) <> 0
  AND i.installment_status IN ('Paid','Overdue','Due');

-- Customer activity: 100,000 daily/channel activity records.
INSERT INTO fact_customer_activity
(customer_key, date_key, channel_key, login_count, transfer_count,
 bill_payment_count, failed_login_attempts, mobile_app_minutes)
SELECT
    1 + MOD(h.n*13-1, 20000),
    CAST(DATE_FORMAT(DATE_SUB(CURDATE(), INTERVAL MOD(h.n*7, 1000) DAY), '%Y%m%d') AS UNSIGNED),
    1 + MOD(h.n*5, 7),
    MOD(h.n*7, 15),
    MOD(h.n*3, 8),
    MOD(h.n*11, 6),
    CASE WHEN MOD(h.n, 37) = 0 THEN 3 ELSE MOD(h.n, 2) END,
    MOD(h.n*17, 180)
FROM helper_numbers h
JOIN dim_date d
  ON d.full_date = DATE_SUB(CURDATE(), INTERVAL MOD(h.n*7, 1000) DAY)
WHERE h.n <= 100000;

-- Account balance snapshots: one snapshot per account for the current date.
INSERT INTO fact_account_balances
(account_key, customer_key, date_key, opening_balance, closing_balance,
 available_balance, hold_amount)
SELECT
    a.account_key,
    a.customer_key,
    CAST(DATE_FORMAT(CURDATE(), '%Y%m%d') AS UNSIGNED),
    ROUND(a.current_balance - MOD(a.account_key*7, 1500), 2),
    a.current_balance,
    ROUND(a.current_balance - MOD(a.account_key*3, 250), 2),
    ROUND(MOD(a.account_key*3, 250), 2)
FROM dim_account a
JOIN dim_date d ON d.full_date = CURDATE();

-- =====================================================================
-- 6. INDEXES FOR COMMON PRACTICE QUERIES
-- =====================================================================

CREATE INDEX idx_customer_credit_score ON dim_customer(credit_score);
CREATE INDEX idx_customer_status ON dim_customer(customer_status);
CREATE INDEX idx_account_customer ON dim_account(customer_key);
CREATE INDEX idx_loan_status ON dim_loan(loan_status);
CREATE INDEX idx_loan_customer ON dim_loan(customer_key);
CREATE INDEX idx_installment_status ON fact_loan_installments(installment_status);
CREATE INDEX idx_payment_status ON fact_loan_payments(payment_status);

-- =====================================================================
-- 7. VALIDATION: COUNTS AND FOREIGN-KEY ORPHAN CHECKS
-- Every orphan count should be zero.
-- =====================================================================

SELECT 'helper_numbers' AS table_name, COUNT(*) AS row_count FROM helper_numbers
UNION ALL SELECT 'dim_date', COUNT(*) FROM dim_date
UNION ALL SELECT 'dim_location', COUNT(*) FROM dim_location
UNION ALL SELECT 'dim_branch', COUNT(*) FROM dim_branch
UNION ALL SELECT 'dim_customer', COUNT(*) FROM dim_customer
UNION ALL SELECT 'dim_employee', COUNT(*) FROM dim_employee
UNION ALL SELECT 'dim_account', COUNT(*) FROM dim_account
UNION ALL SELECT 'dim_channel', COUNT(*) FROM dim_channel
UNION ALL SELECT 'dim_transaction_type', COUNT(*) FROM dim_transaction_type
UNION ALL SELECT 'dim_card', COUNT(*) FROM dim_card
UNION ALL SELECT 'dim_loan', COUNT(*) FROM dim_loan
UNION ALL SELECT 'fact_transactions', COUNT(*) FROM fact_transactions
UNION ALL SELECT 'fact_card_transactions', COUNT(*) FROM fact_card_transactions
UNION ALL SELECT 'fact_loan_installments', COUNT(*) FROM fact_loan_installments
UNION ALL SELECT 'fact_loan_payments', COUNT(*) FROM fact_loan_payments
UNION ALL SELECT 'fact_customer_activity', COUNT(*) FROM fact_customer_activity
UNION ALL SELECT 'fact_account_balances', COUNT(*) FROM fact_account_balances
ORDER BY table_name;

SELECT 'accounts_without_customer' AS check_name, COUNT(*) AS issue_count
FROM dim_account a LEFT JOIN dim_customer c ON c.customer_key = a.customer_key
WHERE c.customer_key IS NULL
UNION ALL
SELECT 'transactions_without_account', COUNT(*)
FROM fact_transactions f LEFT JOIN dim_account a ON a.account_key = f.account_key
WHERE a.account_key IS NULL
UNION ALL
SELECT 'card_transactions_without_card', COUNT(*)
FROM fact_card_transactions f LEFT JOIN dim_card c ON c.card_key = f.card_key
WHERE c.card_key IS NULL
UNION ALL
SELECT 'installments_without_loan', COUNT(*)
FROM fact_loan_installments i LEFT JOIN dim_loan l ON l.loan_key = i.loan_key
WHERE l.loan_key IS NULL
UNION ALL
SELECT 'payments_without_installment', COUNT(*)
FROM fact_loan_payments p LEFT JOIN fact_loan_installments i ON i.installment_key = p.installment_key
WHERE i.installment_key IS NULL;

-- A few sample rows for a quick visual check in Workbench
SELECT * FROM dim_customer ORDER BY customer_key LIMIT 10;
SELECT * FROM dim_account ORDER BY account_key LIMIT 10;
SELECT * FROM fact_transactions ORDER BY transaction_key LIMIT 10;
SELECT * FROM fact_loan_installments ORDER BY installment_key LIMIT 10;
SELECT * FROM fact_loan_payments ORDER BY payment_key LIMIT 10;

-- Restore original FK-check setting
SET FOREIGN_KEY_CHECKS = @OLD_FOREIGN_KEY_CHECKS;

-- END OF BANKING ANALYTICS PRACTICE DATABASE SCRIPT
