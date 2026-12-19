# Banking Data Analysis Project (SQL)

## Project Overview
This project explores a banking data warehouse using SQL to analyze transactions, customer activity, accounts, cards, loans, and payment behavior. The goal is to turn raw banking data into useful business information that can support monitoring, customer analysis, and operational decision-making.

> **Note:** This repository contains SQL queries, not exported query results. Therefore, the insights below describe the business questions and analysis opportunities addressed by the queries; they do not claim specific numerical findings from the data.

## Database
- **Database:** `banking_dw`
- **Main fact tables:**
  - `fact_transactions`
  - `fact_customer_activity`
  - `fact_card_transactions`
  - `fact_loan_installments`
  - `fact_loan_payments`
- **Main dimension tables:**
  - `dim_customer`
  - `dim_account`
  - `dim_location`
  - `dim_branch`
  - `dim_transaction_type`
  - `dim_channel`
  - `dim_card`
  - `dim_loan`

## Analysis Areas

### 1. Transaction Analysis
- Retrieve the latest transactions and sort them by timestamp and amount.
- Identify completed transactions that are either flagged as potentially fraudulent or exceed a specified amount threshold.
- Compare transaction types and categories using transaction count, total transaction value, and average transaction value.
- Summarize completed transaction activity by month.

### 2. Customer and Account Analysis
- Combine customer, account, branch, and location information.
- Review active accounts and rank them by current balance.
- Identify customers whose average transaction amount is above the overall average of completed transactions.
- Build a customer-level transaction summary including most recent transaction date, transaction count, total amount, and average amount.

### 3. Digital Channel and Customer Activity
- Compare customer activity across channels using:
  - Login counts
  - Transfer counts
  - Bill payment counts
  - Failed login attempts
  - Mobile app usage time
- Identify customers with more than 10 failed login attempts for further review.

### 4. Card Transaction Analysis
- Analyze card transaction volume and total transaction value by customer and card type.
- Rank the highest-value customer/card-type combinations.

### 5. Loan and Repayment Analysis
- Aggregate loan installment information, including total installments, paid installments, and scheduled installment value.
- Compare scheduled installment amounts with recorded loan payments.
- Use `LEFT JOIN` and `COALESCE` to retain loans even when related installment or payment records are missing.

### 6. Time-Based and Behavioral Analysis
- Break down completed transaction value by year, quarter, and month over the latest 12-month period represented in the data.
- Calculate month-over-month changes in transaction value using `LAG()`.
- Use `LEAD()` to examine the time and amount of each customer's next transaction, and calculate the number of minutes between consecutive transactions.

## Key Business Insights & Questions

The SQL analysis is designed to help investigate the following business questions:

1. **Transaction monitoring:** Which recent transactions are the largest, and which completed transactions meet the fraud-flag or high-value review criteria?
2. **Transaction mix:** Which transaction types and categories contribute the most to total completed transaction value?
3. **Channel performance:** Which banking channels generate the most logins, transfers, and bill payments?
4. **Digital security:** Which customers have unusually high failed-login counts and may require additional investigation?
5. **Customer value:** Which customers have higher-than-average transaction amounts, and which customers contribute the largest transaction totals?
6. **Account portfolio:** Which active accounts have the highest current balances, and how are they distributed by branch and location?
7. **Card usage:** Which customers and card types account for the highest card transaction values?
8. **Loan repayment tracking:** How do recorded loan payments compare with scheduled installment amounts?
9. **Monthly performance:** How does completed transaction value change from one month to the next, in both absolute and percentage terms?
10. **Customer behavior:** How much time passes between consecutive transactions for each customer?

## SQL Skills Demonstrated

- `SELECT`, `WHERE`, `ORDER BY`, `LIMIT`
- Aggregate functions: `COUNT()`, `SUM()`, `AVG()`, `MAX()`
- `GROUP BY` and `HAVING`
- `INNER JOIN` and `LEFT JOIN`
- Subqueries
- Common Table Expressions (CTEs)
- Conditional aggregation with `CASE`
- Null handling with `COALESCE()` and `NULLIF()`
- Date and time functions: `DATE_FORMAT()`, `YEAR()`, `QUARTER()`, `MONTH()`, `MONTHNAME()`, `DATE_SUB()`, `TIMESTAMPDIFF()`
- Window functions: `LAG()`, `LEAD()`, and `COUNT() OVER()`
- Views: `CREATE OR REPLACE VIEW`
- Stored procedures with input parameters
- Multi-table joins and business-oriented aggregations

## Project Structure

```text
Banking-Data-Analysis/
│
├── Project SQL 4.sql
└── README.md
```

## How to Use
1. Create or connect to a MySQL database named `banking_dw`.
2. Make sure the required fact and dimension tables exist.
3. Open `Project SQL 4.sql` in MySQL Workbench or another MySQL-compatible SQL editor.
4. Execute the queries in order, checking that the database schema and column names match.
5. Review the returned result sets to identify actual business findings.

## Conclusion
This project demonstrates how SQL can be used to analyze a banking data warehouse across transactions, customers, digital channels, cards, and loans. It combines foundational querying with advanced techniques such as CTEs, window functions, views, and stored procedures to answer practical banking business questions.

---
**Tools:** MySQL | SQL  
**Focus:** Banking Analytics | Customer Analysis | Transaction Monitoring | Loan Analysis
