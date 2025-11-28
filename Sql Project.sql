

CREATE DATABASE project
USE project


CREATE TABLE sales_store(
transaction_id		VARCHAR(15),
customer_id			VARCHAR(15),
customer_name		VARCHAR(30),
customer_age		INT,
gender				VARCHAR(15),
product_id			VARCHAR(15),
product_name		VARCHAR(15),
product_category	VARCHAR(15),
quantiy				INT,
prce				FLOAT,
payment_mode		VARCHAR(15),
purchase_date		DATE,
time_of_purchase	TIME,
status				VARCHAR(15)
)

SELECT * FROM sales_store

------------------------------------------------------------------
--STEP 1) IMPORTING CSV DATASET INTO SSMS USING BULK INSERT METHOD
------------------------------------------------------------------

SET DATEFORMAT dmy
BULK INSERT sales_store
FROM 'C:\Users\DELL\Desktop\sales.csv'
	WITH(
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			ROWTERMINATOR = '\n'
		)

		
SELECT * FROM sales_store

------------------------------------------------------------------
--STEP 2) DATA CLEANING
------------------------------------------------------------------

--create a copy of the above dataset

SELECT * INTO sales
FROM sales_store

SELECT * FROM sales

--STEP 1:- Check for Duplicates

SELECT transaction_id, COUNT(*) as count
FROM sales
GROUP BY transaction_id
HAVING COUNT(*)>1

TXN240646	2
TXN342128	2
TXN855235	2
TXN981773	2

--OR

WITH cte
as
(
SELECT	*,
		ROW_NUMBER() OVER (PARTITION BY transaction_id ORDER BY transaction_id) as rownumber
FROM sales
)
SELECT * FROM cte WHERE rownumber>1
--
SELECT	*
FROM sales
WHERE transaction_id IN ('TXN240646','TXN342128','TXN855235','TXN981773')

--Deleting Duplicates

WITH cte
as
(
SELECT	*,
		ROW_NUMBER() OVER (PARTITION BY transaction_id ORDER BY transaction_id) as rownumber
FROM sales
)
DELETE FROM cte WHERE rownumber>1


--STEP 2:- Correction of Headers

EXEC sp_rename 'sales.quantiy','quantity','COLUMN'

EXEC sp_rename 'sales.prce','price','COLUMN'

--STEP 2:- Check Column Data Types

SELECT COLUMN_NAME,DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'sales'

--STEP 2:- Find NULL values

DECLARE @SQL NVARCHAR(MAX) = '';

SELECT @SQL = STRING_AGG(
	'SELECT ''' + COLUMN_NAME + ''' AS ColumnName,
	COUNT(*) AS NullCount
	FROM ' + QUOTENAME(TABLE_SCHEMA) + '.sales
	WHERE ' + QUOTENAME(COLUMN_NAME) + ' IS NULL',
	' UNION ALL '
)
WITHIN GROUP (ORDER BY COLUMN_NAME)
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'sales';

--Execute the dynamic sql
EXEC sp_executesql @SQL;

--Treating null

SELECT * FROM sales
WHERE transaction_id IS NULL
OR
customer_id IS NULL
OR
customer_name IS NULL
OR
customer_age IS NULL
OR
gender IS NULL
OR
product_id IS NULL
OR
product_name IS NULL
OR
product_category IS NULL
OR
quantity IS NULL
OR
price IS NULL
OR
payment_mode IS NULL
OR
purchase_date IS NULL
OR
time_of_purchase IS NULL
OR
status IS NULL

--1
DELETE FROM sales
WHERE transaction_id IS NULL

--2
SELECT * FROM sales
WHERE customer_id = 'CUST1003'

UPDATE sales
SET customer_name = 'Mahika Saini',customer_age = 35,gender ='Male'
WHERE transaction_id = 'TXN432798'

--3
SELECT * FROm sales
WHERE customer_name='Ehsaan Ram'

UPDATE sales
SET customer_id= 'CUST9494'
WHERE transaction_id = 'TXN977900'

--4
SELECT * FROM sales
WHERE customer_name = 'Damini Raju'

UPDATE sales
SET customer_id = 'CUST1401'
WHERE transaction_id = 'TXN985663'

--STEP 3:- Data Cleaning for gender and payment_mode columns

SELECT DISTINCT gender FROM sales

UPDATE sales
SET gender = 'M'
where gender ='Male'

UPDATE sales
SET gender = 'F'
where gender ='Female'

--
SELECT DISTINCT payment_mode FROM sales

UPDATE sales
SET payment_mode = 'Credit Card'
WHERE payment_mode = 'CC'


------------------------------------------------------------------
--STEP 3) DATA ANALYSIS
------------------------------------------------------------------
--1. WHAT ARE THE TOP 5 MOST SELLING PRODUCTS BY QUANTITY?

-- (Business Problem : We don't know which products are most in demand?)

SELECT  TOP 5 product_name,sum(quantity) as Total_Quantity
FROM sales
GROUP BY product_name
ORDER BY sum(quantity) DESC

--2. WHICH PRODUCTS ARE MOST FREQUENTLY CANCELLED?

-- (Business Problem : Frequent cancellation affect revenue and customer trust)

SELECT TOP 5 product_name, COUNT(*) as cancelled
FROM sales
WHERE status = 'cancelled'
GROUP BY product_name
ORDER BY cancelled DESC


--3. WHAT TIME OF THE DAY HAS HIGHEST NUMBER OF PURCHASES

-- (Business Problem : Find the peak sales hours of the day )

SELECT
	CASE	
		WHEN DATEPART(HOUR,time_of_purchase) BETWEEN 0 AND 5 OR DATEPART(HOUR,time_of_purchase) BETWEEN 21 AND 23 THEN 'NIGHT'
		WHEN DATEPART(HOUR,time_of_purchase) BETWEEN 6 AND 11 THEN 'MORNING'
		WHEN DATEPART(HOUR,time_of_purchase) BETWEEN 12 AND 17 THEN 'AFTER NOON'
		WHEN DATEPART(HOUR,time_of_purchase) BETWEEN 18 AND 20 THEN 'EVENING'
		END AS time_of_day,
	COUNT(*) AS total_number_of_purchases
from sales
GROUP BY 
	CASE	
		WHEN DATEPART(HOUR,time_of_purchase) BETWEEN 0 AND 5 OR DATEPART(HOUR,time_of_purchase) BETWEEN 21 AND 23 THEN 'NIGHT'
		WHEN DATEPART(HOUR,time_of_purchase) BETWEEN 6 AND 11 THEN 'MORNING'
		WHEN DATEPART(HOUR,time_of_purchase) BETWEEN 12 AND 17 THEN 'AFTER NOON'
		WHEN DATEPART(HOUR,time_of_purchase) BETWEEN 18 AND 20 THEN 'EVENING'
		END
ORDER BY total_number_of_purchases DESC

--4. WHO ARE THE TOP 5 HIGHEST SPENDING CUSTOMERS

-- (Business Problem : Identify VIP Customers)

SELECT	TOP 5 customer_id, 
		customer_name,
		FORMAT(sum(price*quantity),'C0','en-IN') as total_amount_spend 
FROM sales
GROUP BY customer_id,customer_name
ORDER BY SUM(price*quantity) DESC

--5) WHICH PRODUCT CATEGORIES GENERATE THE HIGHEST REVENUE

-- (Business Problem : Identify the top performing products)

SELECT	product_category,
		FORMAT(SUM(quantity * price),'C0','en-IN') as Revenue 
FROM sales
GROUP BY product_category
ORDER BY SUM(quantity * price) DESC

--6. WHAT IS THE RETURN OR CANCELLATION RATE PER CATEGORY

-- (Business Problem : Which products have quality ar other unreliable issues?)

--cancellation
SELECT	product_category,
		CAST(COUNT(CASE WHEN status = 'cancelled' THEN 1 END)*100/COUNT(*) AS VARCHAR)+' %' AS cancelled_percentage
FROM sales
GROUP BY product_category
ORDER BY cancelled_percentage DESC

--return
SELECT	product_category,
		CAST(COUNT(CASE WHEN status = 'cancelled' THEN 1 END)*100/COUNT(*) AS VARCHAR)+' %' AS cancelled_percentage
FROM sales
GROUP BY product_category
ORDER BY cancelled_percentage DESC

--7. WHAT IS THE MOST PREFERRED PAYMENT MODE

-- (Business Problem : Which payment mode do customers prefer the most?)

SELECT payment_mode, COUNT(*) AS total_count
FROM sales
GROUP BY payment_mode
ORDER BY total_count DESC

--8. HOW DOES AGE GROUP AFFECT BUSINESS BEHAVIOUR?

-- (Business Problem : Understand Customer Demographics?)

SELECT	CASE
			WHEN customer_age BETWEEN 18 AND 25 THEN '18-25'
			WHEN customer_age BETWEEN 26 AND 35 THEN '26-35'
			WHEN customer_age BETWEEN 36 AND 50 THEN '36-50'
			ELSE '51+'
			END AS age_group,
		FORMAT(SUM(quantity*price),'C0','en-IN') AS revenue
FROM SALES
GROUP BY 
	CASE
		WHEN customer_age BETWEEN 18 AND 25 THEN '18-25'
		WHEN customer_age BETWEEN 26 AND 35 THEN '26-35'
		WHEN customer_age BETWEEN 36 AND 50 THEN '36-50'
		ELSE '51+'
		END
ORDER BY SUM(quantity*price) DESC

--9. WHAT IS THE MONTHLY SALES TREND

-- (Business Problem : Sales fluctuation month-wise?)

WITH CTE AS
(
SELECT	FORMAT(purchase_date,'yyyy-MM') AS yearmonth,
		SUM(quantity*price) as revenue
FROM sales
GROUP BY FORMAT(purchase_date,'yyyy-MM')
),
CTE2 AS
(
SELECT	yearmonth, 
		revenue, 
		LAG(revenue) OVER (ORDER BY yearmonth) AS prev_month_revenue
from CTE
)
SELECT	yearmonth, 
		revenue, 
		prev_month_revenue, 
		revenue-isnull(prev_month_revenue,revenue) as trend
from CTE2;

--10. ARE CERTAIN GENDER BUYING MORE SPECIFIC PRODUCT CATEGORY

-- (Business Problem : Gender based product preference?)

SELECT	gender,
		product_category,
		COUNT(*) AS purchases
FROM sales
GROUP BY gender, product_category
ORDER BY product_category

--using pivot

SELECT * 
FROM
(
	SELECT gender,product_category
	FROM sales
) AS source_table
PIVOT
(
	COUNT(gender)
	FOR gender in ([M],[F])
) as PivotTable
ORDER BY product_category DESC




 