/*
PROJECT: Healthcare Data Business Analysis
DATABASE: MySQL 8.0+
SOURCE FILE: healthcare_dataset_clean (1).csv
SOURCE SIZE: 54,860 rows x 15 columns

SETUP
1. Create/select a database, for example: CREATE DATABASE healthcare_analytics;
2. Import the CSV into the table healthcare_records using MySQL Workbench:
   Schemas > Tables > Table Data Import Wizard.
3. Map the columns to the table structure below (or create the table first).
4. If importing through the wizard, ensure dates are DATE and Billing_Amount is DECIMAL.

IMPORTANT:
- The source has no unique patient ID or visit ID. Do not claim readmission rates,
  unique-patient counts, or patient-level histories from this dataset.
- These queries analyze recorded hospital encounters/rows.
*/

CREATE DATABASE IF NOT EXISTS healthcare_analytics;
USE healthcare_analytics;

CREATE TABLE IF NOT EXISTS healthcare_records (
    record_id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    patient_name VARCHAR(150),
    age INT,
    gender VARCHAR(30),
    blood_type VARCHAR(5),
    medical_condition VARCHAR(100),
    date_of_admission DATE,
    doctor VARCHAR(150),
    hospital VARCHAR(255),
    insurance_provider VARCHAR(100),
    billing_amount DECIMAL(12,2),
    room_number INT,
    admission_type VARCHAR(50),
    discharge_date DATE,
    medication VARCHAR(100),
    test_results VARCHAR(100)
);

-- QUICK DATA VALIDATION
-- Q1. Total records and basic billing summary
SELECT
    COUNT(*) AS total_records,
    ROUND(SUM(billing_amount), 2) AS total_billed_revenue,
    ROUND(AVG(billing_amount), 2) AS average_bill,
    MIN(billing_amount) AS minimum_bill,
    MAX(billing_amount) AS maximum_bill
FROM healthcare_records;

-- Q2. Check missing values in important columns
SELECT
    SUM(patient_name IS NULL OR TRIM(patient_name) = '') AS missing_name,
    SUM(age IS NULL) AS missing_age,
    SUM(medical_condition IS NULL OR TRIM(medical_condition) = '') AS missing_condition,
    SUM(hospital IS NULL OR TRIM(hospital) = '') AS missing_hospital,
    SUM(billing_amount IS NULL) AS missing_billing,
    SUM(date_of_admission IS NULL) AS missing_admission_date,
    SUM(discharge_date IS NULL) AS missing_discharge_date
FROM healthcare_records;

-- Q3. Check invalid ages, negative bills, and discharge before admission
SELECT *
FROM healthcare_records
WHERE age < 0 OR age > 120
   OR billing_amount < 0
   OR (date_of_admission IS NOT NULL AND discharge_date IS NOT NULL
       AND discharge_date < date_of_admission);

-- BUSINESS ANALYSIS

-- Q4. Which hospitals have the highest number of recorded admissions?
SELECT hospital, COUNT(*) AS admission_records
FROM healthcare_records
GROUP BY hospital
ORDER BY admission_records DESC
LIMIT 10;

-- Q5. Which hospitals generate the highest total billing amount?
SELECT hospital,
       COUNT(*) AS admission_records,
       ROUND(SUM(billing_amount), 2) AS total_billing,
       ROUND(AVG(billing_amount), 2) AS average_bill
FROM healthcare_records
GROUP BY hospital
ORDER BY total_billing DESC
LIMIT 10;

-- Q6. Which medical conditions are most common?
SELECT medical_condition, COUNT(*) AS case_count,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM healthcare_records), 2) AS percentage_of_records
FROM healthcare_records
GROUP BY medical_condition
ORDER BY case_count DESC;

-- Q7. Which medical conditions contribute the highest billing?
SELECT medical_condition,
       COUNT(*) AS case_count,
       ROUND(SUM(billing_amount), 2) AS total_billing,
       ROUND(AVG(billing_amount), 2) AS average_bill
FROM healthcare_records
GROUP BY medical_condition
ORDER BY total_billing DESC;

-- Q8. What is the average bill by medical condition?
SELECT medical_condition,
       ROUND(AVG(billing_amount), 2) AS average_bill
FROM healthcare_records
GROUP BY medical_condition
ORDER BY average_bill DESC;

-- Q9. What is the distribution of admission types?
SELECT admission_type, COUNT(*) AS admission_count,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM healthcare_records), 2) AS percentage
FROM healthcare_records
GROUP BY admission_type
ORDER BY admission_count DESC;

-- Q10. Which admission types have the highest average billing?
SELECT admission_type,
       COUNT(*) AS admission_count,
       ROUND(AVG(billing_amount), 2) AS average_bill,
       ROUND(SUM(billing_amount), 2) AS total_billing
FROM healthcare_records
GROUP BY admission_type
ORDER BY average_bill DESC;

-- Q11. What is the monthly admission trend?
SELECT DATE_FORMAT(date_of_admission, '%Y-%m') AS admission_month,
       COUNT(*) AS admission_records
FROM healthcare_records
WHERE date_of_admission IS NOT NULL
GROUP BY DATE_FORMAT(date_of_admission, '%Y-%m')
ORDER BY admission_month;

-- Q12. Which years have the highest admission volume?
SELECT YEAR(date_of_admission) AS admission_year,
       COUNT(*) AS admission_records
FROM healthcare_records
WHERE date_of_admission IS NOT NULL
GROUP BY YEAR(date_of_admission)
ORDER BY admission_records DESC;

-- Q13. How does billing vary by insurance provider?
SELECT insurance_provider,
       COUNT(*) AS admission_records,
       ROUND(SUM(billing_amount), 2) AS total_billing,
       ROUND(AVG(billing_amount), 2) AS average_bill
FROM healthcare_records
GROUP BY insurance_provider
ORDER BY total_billing DESC;

-- Q14. Which insurance providers have the highest average bill?
SELECT insurance_provider,
       ROUND(AVG(billing_amount), 2) AS average_bill
FROM healthcare_records
GROUP BY insurance_provider
ORDER BY average_bill DESC;

-- Q15. What is the patient-record distribution by age group?
SELECT
    CASE
        WHEN age < 18 THEN 'Under 18'
        WHEN age BETWEEN 18 AND 30 THEN '18-30'
        WHEN age BETWEEN 31 AND 45 THEN '31-45'
        WHEN age BETWEEN 46 AND 60 THEN '46-60'
        WHEN age > 60 THEN 'Above 60'
        ELSE 'Unknown'
    END AS age_group,
    COUNT(*) AS record_count
FROM healthcare_records
GROUP BY age_group
ORDER BY MIN(age);

-- Q16. What is the average billing by age group?
SELECT
    CASE
        WHEN age < 18 THEN 'Under 18'
        WHEN age BETWEEN 18 AND 30 THEN '18-30'
        WHEN age BETWEEN 31 AND 45 THEN '31-45'
        WHEN age BETWEEN 46 AND 60 THEN '46-60'
        WHEN age > 60 THEN 'Above 60'
        ELSE 'Unknown'
    END AS age_group,
    COUNT(*) AS record_count,
    ROUND(AVG(billing_amount), 2) AS average_bill
FROM healthcare_records
GROUP BY age_group
ORDER BY MIN(age);

-- Q17. What is the gender distribution across recorded admissions?
SELECT gender, COUNT(*) AS record_count,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM healthcare_records), 2) AS percentage
FROM healthcare_records
GROUP BY gender
ORDER BY record_count DESC;

-- Q18. What are the average hospital stay durations by medical condition?
SELECT medical_condition,
       COUNT(*) AS records_with_valid_dates,
       ROUND(AVG(DATEDIFF(discharge_date, date_of_admission)), 2) AS average_stay_days
FROM healthcare_records
WHERE date_of_admission IS NOT NULL
  AND discharge_date IS NOT NULL
  AND discharge_date >= date_of_admission
GROUP BY medical_condition
ORDER BY average_stay_days DESC;

-- Q19. Which hospitals have the longest average stay?
SELECT hospital,
       COUNT(*) AS records_with_valid_dates,
       ROUND(AVG(DATEDIFF(discharge_date, date_of_admission)), 2) AS average_stay_days
FROM healthcare_records
WHERE date_of_admission IS NOT NULL
  AND discharge_date IS NOT NULL
  AND discharge_date >= date_of_admission
GROUP BY hospital
HAVING COUNT(*) >= 10
ORDER BY average_stay_days DESC
LIMIT 10;

-- Q20. What are the test-result outcomes?
SELECT test_results, COUNT(*) AS result_count,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM healthcare_records), 2) AS percentage
FROM healthcare_records
GROUP BY test_results
ORDER BY result_count DESC;

-- Q21. Which medical conditions have the highest proportion of abnormal test results?
SELECT medical_condition,
       COUNT(*) AS total_records,
       SUM(LOWER(TRIM(test_results)) = 'abnormal') AS abnormal_records,
       ROUND(
           100.0 * SUM(LOWER(TRIM(test_results)) = 'abnormal') / NULLIF(COUNT(test_results), 0),
           2
       ) AS abnormal_percentage
FROM healthcare_records
GROUP BY medical_condition
ORDER BY abnormal_percentage DESC;

-- Q22. Which medications are most frequently recorded?
SELECT medication, COUNT(*) AS prescription_records
FROM healthcare_records
GROUP BY medication
ORDER BY prescription_records DESC;

-- Q23. What is the average bill by medication?
SELECT medication,
       COUNT(*) AS record_count,
       ROUND(AVG(billing_amount), 2) AS average_bill,
       ROUND(SUM(billing_amount), 2) AS total_billing
FROM healthcare_records
GROUP BY medication
ORDER BY average_bill DESC;

-- Q24. Which doctors have the highest number of recorded cases?
SELECT doctor, COUNT(*) AS case_count,
       ROUND(AVG(billing_amount), 2) AS average_bill
FROM healthcare_records
GROUP BY doctor
ORDER BY case_count DESC
LIMIT 10;

-- Q25. Which doctors have the highest total billing associated with their records?
SELECT doctor, COUNT(*) AS case_count,
       ROUND(SUM(billing_amount), 2) AS total_billing
FROM healthcare_records
GROUP BY doctor
ORDER BY total_billing DESC
LIMIT 10;

-- Q26. Which blood groups are most common in the records?
SELECT blood_type, COUNT(*) AS record_count
FROM healthcare_records
GROUP BY blood_type
ORDER BY record_count DESC;

-- Q27. Which hospitals have the highest average bill, with at least 10 records?
SELECT hospital, COUNT(*) AS record_count,
       ROUND(AVG(billing_amount), 2) AS average_bill
FROM healthcare_records
GROUP BY hospital
HAVING COUNT(*) >= 10
ORDER BY average_bill DESC
LIMIT 10;

-- Q28. Compare average billing across admission type and medical condition.
SELECT admission_type, medical_condition,
       COUNT(*) AS record_count,
       ROUND(AVG(billing_amount), 2) AS average_bill
FROM healthcare_records
GROUP BY admission_type, medical_condition
ORDER BY admission_type, average_bill DESC;

-- Q29. Which month has the highest total billing?
SELECT DATE_FORMAT(date_of_admission, '%Y-%m') AS admission_month,
       COUNT(*) AS admission_records,
       ROUND(SUM(billing_amount), 2) AS total_billing
FROM healthcare_records
WHERE date_of_admission IS NOT NULL
GROUP BY DATE_FORMAT(date_of_admission, '%Y-%m')
ORDER BY total_billing DESC
LIMIT 1;

-- Q30. Create a hospital-level KPI summary for a dashboard.
SELECT hospital,
       COUNT(*) AS total_admission_records,
       ROUND(SUM(billing_amount), 2) AS total_billing,
       ROUND(AVG(billing_amount), 2) AS average_billing,
       ROUND(AVG(age), 1) AS average_age,
       ROUND(AVG(DATEDIFF(discharge_date, date_of_admission)), 1) AS average_stay_days
FROM healthcare_records
GROUP BY hospital
ORDER BY total_billing DESC;
