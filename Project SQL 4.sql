USE banking_dw ; 

-- PART 1
 

-- 1 

SELECT transaction_key , transaction_reference ,
transaction_timestamp , customer_key , account_key , 
amount , transaction_status , fraud_flag 
FROM fact_transactions 
ORDER BY transaction_timestamp DESC  , amount DESC 
LIMIT 50 ; 

 
 -- 2 
 
 SELECT transaction_reference , transaction_timestamp , amount , 
 customer_key , account_key , transaction_status 
 FROM fact_transactions 
 WHERE transaction_status = 'Completed' AND ( fraud_flag = TRUE  OR amount > 10000 ) 
 ORDER BY amount DESC ;
 
 -- 3 
 
 SELECT dt.transaction_type , dt.category , COUNT(ft.transaction_key) AS total_transactions , ft.transaction_status 
 , SUM(ft.amount) AS total_amount , AVG(ft.amount) AS avg_amount 
 FROM fact_transactions ft
 INNER JOIN dim_transaction_type dt ON ft.transaction_type_key = dt.transaction_type_key 
 WHERE ft.transaction_status = 'Completed'
 GROUP BY  dt.transaction_type , dt.category , ft.transaction_status 
 ORDER BY SUM(ft.amount) DESC ; 
 
 
-- 4 

SELECT dc.channel_name , SUM(fc.login_count) AS total_logins , 
SUM(fc.transfer_count) AS total_transfer , SUM(fc.bill_payment_count) AS total_payments , 
SUM(fc.failed_login_attempts) AS total_failds , SUM(fc.mobile_app_minutes) AS total_apps 
FROM fact_customer_activity fc 
INNER JOIN dim_channel dc ON dc.channel_key = fc.channel_key 
GROUP BY dc.channel_name ;


-- PART 2 

-- 5 

SELECT c.customer_id , CONCAT(c.first_name , " " , c.last_name ) AS customer_name , 
a.account_number , a.account_type , a.currency_code , a.current_balance , 
b.branch_name , l.city , l.country 
FROM dim_customer c 
INNER JOIN dim_account a ON a.customer_key = c.customer_key 
INNER JOIN dim_location l ON l.location_key = c.location_key 
INNER JOIN dim_branch b ON a.branch_key = b.branch_key 
WHERE  a.account_status = 'active' 
ORDER BY a.current_balance  DESC 
LIMIT 100 ; 

-- 6 

SELECT CONCAT(c.first_name , " " , c.last_name ) AS customer_name , ca.card_type , 
COUNT(fc.card_transaction_key) AS total_card_transactions , sum(fc.transaction_amount) AS total_amount 
FROM fact_card_transactions fc 
INNER JOIN dim_account a ON a.account_key = fc.account_key 
INNER JOIN dim_customer c ON c.customer_key = fc.customer_key 
INNER JOIN dim_card ca ON ca.card_key = fc.card_key 
GROUP BY CONCAT(c.first_name , " " , c.last_name ) ,  ca.card_type 
ORDER BY sum(fc.transaction_amount) DESC
LIMIT 20 ; 

-- 7 

SELECT c.customer_key , CONCAT(c.first_name ," ", c.last_name) AS customer_name , 
AVG(ft.amount) avg_amount 
FROM dim_customer c 
INNER JOIN fact_transactions ft ON c.customer_key = ft.customer_key 
GROUP BY c.customer_key , CONCAT(c.first_name ," ", c.last_name)
HAVING AVG(ft.amount) > ( 
                                     SELECT AVG(amount) FROM fact_transactions
                                     WHERE transaction_status = 'Completed');
                                    
-- 8 

WITH installments AS( 
                     SELECT loan_key , COUNT(installment_key) AS total_installments , 
                     COUNT( CASE 
                      WHEN installment_status = 'Paid' THEN installment_key 
	                  END) AS paid_istallment_count ,
                     SUM(installment_amount) AS total_scheduled_installments 
                     FROM fact_loan_installments 
                     GROUP BY loan_key ) ,
Payments AS ( SELECT loan_key , SUM(payment_amount) AS total_payments 
              FROM fact_loan_payments 
              GROUP BY loan_key )

         SELECT CONCAT(c.first_name ," " ,c.last_name) AS customer_name , l.loan_number , 
			    l.principal_amount , COALESCE( i.total_installments , 0) AS total_installments ,
                COALESCE(i.total_scheduled_installments ,0) AS total_scheduled_installments , 
                COALESCE(p.total_payments , 0) AS total_payments 
                FROM dim_loan l 
                LEFT JOIN dim_customer c ON c.customer_key = l.customer_key 
                LEFT JOIN installments i ON i.loan_key = l.loan_key 
                LEFT JOIN Payments p ON p.loan_key = l.loan_key ;

-- PART 2 

-- 9 

WITH monthly_transaction_summary AS (
                                      SELECT date_format(transaction_timestamp, '%y-%m') AS month , 
                                      COUNT(transaction_key) AS total_transaction , 
                                      SUM(amount) AS total_amount , AVG(amount) AS avg_amount 
                                      FROM fact_transactions
                                      WHERE transaction_status = 'Completed'
                                      GROUP BY date_format(transaction_timestamp, '%y-%m') 
                                      ORDER BY date_format(transaction_timestamp, '%y-%m') ASC ) 
                                      
                       
                            SELECT * FROM monthly_transaction_summary ; 

-- 10 

WITH customer_login_summary AS( 
                                SELECT c.customer_key ,CONCAT(c.first_name ," ", c.last_name ) AS customer_name ,
                                SUM(ca.failed_login_attempts) AS total_failed_attempts , 
                                SUM(ca.login_count) AS total_login_count , 
                                SUM(ca.mobile_app_minutes) AS total_mobile_app_mimutes 
                                FROM dim_customer c 
                                INNER JOIN fact_customer_activity ca ON c.customer_key = ca.customer_key 
                                GROUP BY c.customer_key ,CONCAT(c.first_name ," ", c.last_name )
                                HAVING SUM(ca.failed_login_attempts) > 10
                                )
                                
                                SELECT * FROM customer_login_summary ; 
                                

-- 11 

 CREATE OR REPLACE VIEW vw_customer_transaction_summary AS (
														   SELECT c.customer_key , 
                                                           CONCAT(c.first_name ,c.last_name) AS customer_name , 
                                                            MAX(ft.transaction_timestamp) AS most_recent_transaction ,
															COUNT(ft.transaction_key) AS total_transactions , 
                                                            SUM(ft.amount) AS total_amount , 
                                                            AVG( ft.amount) AS avg_amount 
                                                            FROM dim_customer c 
															LEFT JOIN fact_transactions ft ON c.customer_key = ft.customer_key
                                                            WHERE transaction_status = 'Completed' 
                                                            GROUP BY c.customer_key ,  CONCAT(c.first_name ,c.last_name) 
                                                            ORDER BY SUM(ft.amount) DESC 
                                                            LIMIT 20 );
                                                            
                                                          
									SELECT * FROM vw_customer_transaction_summary ;
                                    
-- 12 
drop procedure if exists sp_customer_transactions;
DELIMITER $$
CREATE  PROCEDURE sp_customer_transactions ( in p_customer_key int ) 
BEGIN 
      SELECT ft.customer_key , ft.transaction_timestamp , dt.transaction_type , dc.channel_name , 
      ft.amount , ft.transaction_status , ft.fraud_flag 
      FROM fact_transactions ft 
      INNER JOIN dim_channel dc ON  dc.channel_key = ft.channel_key 
      INNER JOIN dim_transaction_type dt ON dt.transaction_type_key = ft.transaction_type_key 
      WHERE  ft.customer_key = p_customer_key ;

END $$ 
DELIMITER ; 

                       CALL sp_customer_transactions (4);      
                       
                       
-- 13 

SELECT  YEAR(transaction_timestamp) AS year , 
QUARTER(transaction_timestamp) AS quarter , MONTH(transaction_timestamp) AS month , 
MONTHNAME(transaction_timestamp) AS monthname , SUM(amount) AS total_amount 
FROM fact_transactions 
WHERE transaction_status ='Completed' AND 
transaction_timestamp >= (
						SELECT DATE_SUB(MAX(transaction_timestamp), INTERVAL 12 MONTH) FROM fact_transactions )
GROUP BY YEAR(transaction_timestamp) , MONTH(transaction_timestamp)  , QUARTER(transaction_timestamp) , 
MONTHNAME(transaction_timestamp) ;

-- 14 

WITH monthly AS (
                  SELECT YEAR(transaction_timestamp) AS year ,  MONTH(transaction_timestamp ) AS month 
                  , SUM(amount) AS total_amount 
                  FROM fact_transactions
				  WHERE transaction_status = 'Completed' 
                  GROUP BY YEAR(transaction_timestamp) , MONTH(transaction_timestamp ) ) ,			
                  
                 monthly_range AS( 
                                  SELECT year , month , total_amount ,  
                                  LAG(total_amount) OVER(ORDER BY  year , month ) AS previous_month_value 
                                  FROM monthly )
              
              SELECT * , ( total_amount - previous_month_value) AS absloute_range , 
              (total_amount-previous_month_value ) / NULLIF(previous_month_value,0) *100 AS pct_change 
              FROM monthly_range 
              ORDER BY year , month ; 
              
-- 15 

WITH customer_transactions AS(
							   SELECT customer_key , transaction_key , transaction_timestamp , amount , 
                               LEAD(transaction_timestamp) OVER(PARTITION BY customer_key 
                                                                 ORDER BY transaction_timestamp , transaction_key)  AS 
                                                                 next_transaction_time  , 
								LEAD(amount) OVER(PARTITION BY customer_key 
												  ORDER BY transaction_timestamp , transaction_key )AS 
                                                  next_transaction_amount , 
                                                  COUNT(*) OVER (PARTITION BY customer_key) AS transaction_count
                                                  FROM fact_transactions ) 
                                                  
                                                  
					SELECT customer_key , transaction_key , transaction_timestamp , amount , 
                    next_transaction_time , next_transaction_amount , transaction_count , 
                    timestampdiff(MINUTE , transaction_timestamp , next_transaction_time) AS minute_between 
                    FROM customer_transactions 
                    WHERE transaction_count >= 2 
                    ORDER BY customer_key ,transaction_timestamp 
                    LIMIT 100 ;
                    
                    
                    
                   -- FINISHED 
                    
                                                                     
																 

                



