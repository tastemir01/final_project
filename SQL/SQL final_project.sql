CREATE DATABASE Customers_transactions; 
UPDATE customers SET Gender = NULL WHERE Gender = '';
UPDATE customers SET Age = NULL WHERE Age = '';
ALTER TABLE customers MODIFY AGE INT NULL;

SELECT * FROM customers;
SELECT * FROM transactions;

CREATE TABLE Transactions
(date_new DATE,
Id_check INT,
ID_client INT,
Count_products DECIMAL(10,3),
Sum_payment DECIMAL(10,2)
);

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\TRANSACTIONS_final.csv"
INTO TABLE Transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SHOW VARIABLES LIKE 'secure_file_priv';


#ЗАДАНИЕ 1 Cписок клиентов с непрерывной историей за год

SELECT 
    ID_client,
    AVG(Sum_payment) AS средний_чек_за_год,
    (SUM(Sum_payment) / 12) AS средняя_сумма_покупок_за_месяц,
    COUNT(Id_check) AS количество_всех_операций
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
GROUP BY ID_client
HAVING COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) = 12;

#ЗАДАНИЕ 2

SELECT DATE_FORMAT(date_new, '%Y-%m') AS месяц,
    
#a) средняя сумма чека в месяц
    AVG(Sum_payment) AS средняя_сумма_чека,
    
#b) ср. количество операций в месяц
    AVG(Id_check) AS среднее_количество_операций,
    
#c) ср. количество клиентов, совершавших операции в месяц
    AVG(DISTINCT ID_client) AS среднее_количество_клиентов,
    
#d) доля от общего количества операций за год
    (COUNT(Id_check) / (SELECT COUNT(*) 
    FROM transactions 
    WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01')) * 100 AS доля_операций_от_года,
    
#доля от общей суммы операций за год
    (SUM(Sum_payment) / (SELECT SUM(Sum_payment) 
    FROM transactions 
    WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01')) * 100 AS доля_суммы_от_года

FROM transactions
WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
GROUP BY DATE_FORMAT(date_new, '%Y-%m')
ORDER BY месяц;


#e) % соотношение M/F/NA в каждом месяце с их долей затрат
SELECT 
    DATE_FORMAT(t.date_new, '%Y-%m') AS месяц,
    COALESCE(c.Gender, 'NA') AS пол,
    
#% соотношение операций этого пола от всех операций конкретного месяца
    (COUNT(t.Id_check) / m_totals.total_ops_monthly) * 100 AS процент_операций_пола,
    
#Доля затрат этого пола от общей суммы затрат конкретного месяца
    (SUM(t.Sum_payment) / m_totals.total_sum_monthly) * 100 AS доля_затрат_пола

FROM transactions t
LEFT JOIN customers c ON t.ID_client = c.Id_client
LEFT JOIN (
    SELECT 
        DATE_FORMAT(date_new, '%Y-%m') AS sub_month,
        COUNT(*) AS total_ops_monthly,
        SUM(Sum_payment) AS total_sum_monthly
    FROM transactions
    WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
    GROUP BY DATE_FORMAT(date_new, '%Y-%m')
) m_totals ON DATE_FORMAT(t.date_new, '%Y-%m') = m_totals.sub_month

WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
GROUP BY DATE_FORMAT(t.date_new, '%Y-%m'), COALESCE(c.Gender, 'NA'), m_totals.total_ops_monthly, m_totals.total_sum_monthly
ORDER BY месяц, пол;


#ЗАДАНИЕ 3

SELECT CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) AS квартал,
    CASE 
        WHEN c.Age IS NULL THEN 'NA'
        ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
    END AS возрастная_группа,
    
#Средние показатели группы внутри квартала
    AVG(t.Sum_payment) AS средний_чек_в_квартале,
    (COUNT(t.Id_check) / 3) AS среднее_кол_во_операций_в_месяц,
    
# % внутри конкретного квартала 
    (SUM(t.Sum_payment) / q_totals.total_sum_quarter) * 100 AS процент_от_суммы_квартала,
    (COUNT(t.Id_check) / q_totals.total_ops_quarter) * 100 AS процент_от_операций_квартала

FROM transactions t
LEFT JOIN customers c ON t.ID_client = c.Id_client
LEFT JOIN (SELECT 
        CONCAT(YEAR(date_new), '-Q', QUARTER(date_new)) AS sub_quarter,
        COUNT(*) AS total_ops_quarter,
        SUM(Sum_payment) AS total_sum_quarter
    FROM transactions
    WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
    GROUP BY CONCAT(YEAR(date_new), '-Q', QUARTER(date_new))
) q_totals ON CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) = q_totals.sub_quarter

WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
GROUP BY CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)),
    CASE 
        WHEN c.Age IS NULL THEN 'NA'
        ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
    END,
    q_totals.total_sum_quarter,
    q_totals.total_ops_quarter
ORDER BY квартал, возрастная_группа;

#Сумма и кол-во операций за весь период
SELECT 
    CASE 
        WHEN c.Age IS NULL THEN 'NA'
        ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
    END AS возрастная_группа,
    SUM(t.Sum_payment) AS сумма_за_весь_период,
    COUNT(t.Id_check) AS количество_операций_за_весь_период
FROM transactions t
LEFT JOIN customers c ON t.ID_client = c.Id_client
WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
GROUP BY 
    CASE 
        WHEN c.Age IS NULL THEN 'NA'
        ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
    END;



