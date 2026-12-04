SHOW VARIABLES LIKE 'secure_file_priv';


CREATE TABLE IF NOT EXISTS `Final_project`.`transactions` (
    `date_new` DATE,
    `Id_check` BIGINT,
    `ID_client` INT,
    `Count_product` DOUBLE,
    `Sum_payment` DOUBLE
);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/Transactions.csv'
INTO TABLE `Final_project`.`transactions`
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(@date_new, `Id_check`, `ID_client`, `Count_product`, `Sum_payment`)
SET `date_new` = STR_TO_DATE(TRIM(@date_new), '%d/%m/%Y');

SELECT
    COUNT(*) AS total_rows,
    MIN(`date_new`) AS min_date,
    MAX(`date_new`) AS max_date,
    SUM(`date_new` IS NULL) AS null_dates
FROM `Final_project`.`transactions`;

CREATE TABLE IF NOT EXISTS `Final_project`.`customer_info` (
    `Id_client` INT,
    `Total_amount` DOUBLE,
    `Gender` VARCHAR(10),
    `Age` INT,
    `Count_city` INT,
    `Response_communication` INT,
    `Communication_3month` INT,
    `Tenure` INT
);


LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/customer_info.csv'
INTO TABLE `Final_project`.`customer_info`
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(`Id_client`, `Total_amount`, `Gender`, @age, `Count_city`, `Response_communication`, `Communication_3month`, `Tenure`)
SET `Age` = NULLIF(TRIM(@age), '');

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT `Id_client`) AS unique_clients,
    MIN(`Age`) AS min_age,
    MAX(`Age`) AS max_age
FROM `Final_project`.`customer_info`;

SELECT * FROM customer_info;
SELECT * FROM transactions;

#список клиентов с непрерывной историей за год, то есть каждый месяц на регулярной основе без пропусков за указанный годовой период, 

SELECT Id_client FROM customer_info
WHERE Tenure = 12;

SELECT COUNT(*) FROM customer_info;
SELECT MONTH(date_new) AS month, t.* FROM transactions AS t;
SELECT MAX(date_new), MIN(date_new) FROM transactions;
SELECT date_new, COUNT(ID_client) FROM transactions
GROUP BY date_new 
ORDER BY date_new ASC;
--------------------------------------------------------------------------------------------------
#средний чек за период с 01.06.2015 по 01.06.2016
SELECT ROUND(AVG(Sum_payment), 2) FROM transactions;

--------------------------------------------------------------------------------------------------

#средняя сумма покупок за месяц

SELECT date_new, ROUND(SUM(Sum_payment), 2) as SUM FROM transactions
GROUP BY date_new
ORDER BY date_new ASC;

--------------------------------------------------------------------------------------------------

#, количество всех операций по клиенту за период; информацию в разрезе месяцев
SELECT * FROM customer_info;
SELECT * FROM transactions;

SELECT ID_client, COUNT(Id_check) as COUNT FROM transactions
GROUP BY ID_client
ORDER BY ID_client ASC;
SELECT ID_client, date_new, COUNT(Id_check) as COUNT FROM transactions
GROUP BY ID_client, date_new
ORDER BY ID_client ASC;

--------------------------------------------------------------------------------------------------

#средняя сумма чека в месяц;
SELECT * FROM customer_info;
SELECT * FROM transactions;

SELECT date_new, ROUND(AVG(Sum_payment), 2) as AVG FROM transactions
GROUP BY date_new
ORDER BY date_new ASC; 

--------------------------------------------------------------------------------------------------


#среднее количество операций в месяц;
WITH PRO AS(
SELECT  date_new, COUNT( DISTINCT(Id_check)) AS COUNT FROM transactions
GROUP BY date_new
)

SELECT ROUND(AVG(COUNT), 2) AS AVG FROM PRO; 

--------------------------------------------------------------------------------------------------




#среднее количество клиентов, которые совершали операции;
SELECT * FROM customer_info;
SELECT * FROM transactions;

WITH PRO1 AS(
SELECT date_new, COUNT( DISTINCT(ID_client)) AS COUNT FROM transactions
GROUP BY date_new
)

SELECT ROUND(AVG(COUNT), 2) AS AVG FROM PRO1; 

--------------------------------------------------------------------------------------------------


#долю от общего количества операций за год и долю в месяц от общей суммы операций;
SELECT * FROM customer_info;
SELECT * FROM transactions;

WITH monthly_orders AS (
    SELECT
        YEAR(date_new) AS year_num,
        MONTH(date_new) AS month_num,
        COUNT(DISTINCT Id_check) AS unique_orders_in_month
    FROM transactions
    GROUP BY YEAR(date_new), MONTH(date_new)
)
SELECT
    year_num,
    month_num,
    unique_orders_in_month,
    ROUND(AVG(unique_orders_in_month) OVER (), 2) AS avg_monthly_orders,
    SUM(unique_orders_in_month) OVER () AS total_orders,
    ROUND(
        AVG(unique_orders_in_month) OVER () / NULLIF(SUM(unique_orders_in_month) OVER (), 0),
        6
    ) AS share_of_year
FROM monthly_orders
ORDER BY year_num, month_num;



--------------------------------------------------------------------------------------------------

#вывести % соотношение M/F/NA в каждом месяце с их долей затрат;
SELECT * FROM customer_info;
SELECT * FROM transactions;

WITH PPL AS(
SELECT t.date_new, c.Gender, COUNT(c.Gender) as Folder, ROUND(SUM(t.Sum_payment), 2) as SUMS  FROM transactions t
RIGHT JOIN customer_info c ON t.ID_client = c.Id_client
GROUP BY t.date_new, c.Gender
ORDER BY t.date_new
)

SELECT date_new, Gender, Folder, SUMS, SUM(SUMS) OVER (PARTITION BY date_new) AS Pros,
 ROUND(SUMS*100/SUM(SUMS) OVER (PARTITION BY date_new), 2) AS Pros FROM PPL;


#возрастные группы клиентов с шагом 10 лет и отдельно клиентов, у которых нет данной информации, с параметрами сумма и количество операций за весь период, и поквартально - средние показатели и %.

SELECT
    CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) AS quarter_label,
    CASE
        WHEN c.Age IS NULL OR c.Age < 0 THEN 'NA'
        ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
    END AS age_group,
    ROUND(SUM(t.Sum_payment), 2) AS q_total_sum,
    ROUND(SUM(t.Sum_payment) * 100.0 / SUM(SUM(t.Sum_payment)) OVER (PARTITION BY YEAR(t.date_new), QUARTER(t.date_new)), 2) AS q_sum_share_pct,
    COUNT(*) AS q_ops_cnt,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY YEAR(t.date_new), QUARTER(t.date_new)), 2) AS q_ops_share_pct,
    ROUND(AVG(t.Sum_payment), 2) AS avg_check,
    ROUND(SUM(t.Sum_payment) / NULLIF(COUNT(DISTINCT t.ID_client), 0), 2) AS avg_sum_per_client,
    ROUND(COUNT(*) / NULLIF(COUNT(DISTINCT t.ID_client), 0), 2) AS avg_ops_per_client
FROM transactions t
LEFT JOIN customer_info c ON t.ID_client = c.Id_client
GROUP BY
    YEAR(t.date_new),
    QUARTER(t.date_new),
    quarter_label,
    age_group
ORDER BY
    quarter_label,
    CASE WHEN age_group = 'NA' THEN 1 ELSE 0 END,
    CAST(SUBSTRING_INDEX(age_group, '-', 1) AS UNSIGNED);