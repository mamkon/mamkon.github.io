
-- =====================================================================
-- Hospital Readmission Interventions: SQL Analysis (SQLite)
-- Author: Mamkon Mercy Oyeleke
-- Database: diabetes_readmission.db (built by the Colab notebook)
-- Tables:
--   patients         one row per patient (UCI Diabetes 130-US Hospitals, cleaned)
--   cihi_province    CIHI 30-day readmission rate by province/territory, 2025-2026
--   cihi_trend       CIHI 30-day readmission rate for Canada, 2015-2016 to 2025-2026
--   cihi_breakdown   CIHI rates for Canada by age, gender, income, urban/rural
-- Note: readmit_30 = 1 when the patient was readmitted within 30 days.
-- =====================================================================

-- Q1. Headline KPIs (Key Performance Indicators)
SELECT COUNT(*)                                        AS patients,
       SUM(readmit_30)                                 AS readmitted,
       ROUND(100.0 * AVG(readmit_30), 2)               AS readmit_rate_pct,
       ROUND(AVG(length_of_stay), 2)                   AS avg_stay_days,
       ROUND(100.0 * AVG(discharge_group = 'Transferred to facility'), 1) AS transferred_pct,
       ROUND(100.0 * AVG(a1c_tested = 0), 1)           AS a1c_not_tested_pct
FROM patients;

-- Q2. Pattern: readmission rate by number of past hospital stays
SELECT CASE WHEN prior_inpatient >= 3 THEN '3+' ELSE CAST(prior_inpatient AS TEXT) END AS past_stays,
       COUNT(*) AS patients,
       SUM(readmit_30) AS readmitted,
       ROUND(100.0 * AVG(readmit_30), 1) AS readmit_rate_pct
FROM patients
GROUP BY past_stays
ORDER BY past_stays;

-- Q3. Pattern: readmission rate by discharge destination
SELECT discharge_group,
       COUNT(*) AS patients,
       ROUND(100.0 * AVG(readmit_30), 1) AS readmit_rate_pct
FROM patients
GROUP BY discharge_group
ORDER BY readmit_rate_pct DESC;

-- Q4. Highest-risk segment: 3+ past stays AND sent to another facility
SELECT COUNT(*) AS patients,
       ROUND(100.0 * AVG(readmit_30), 1) AS readmit_rate_pct
FROM patients
WHERE prior_inpatient >= 3
  AND discharge_group = 'Transferred to facility';

-- Q5. Trend across groups: readmission rate by length of stay band
SELECT CASE WHEN length_of_stay <= 2 THEN '1-2'
            WHEN length_of_stay <= 4 THEN '3-4'
            WHEN length_of_stay <= 6 THEN '5-6'
            WHEN length_of_stay <= 9 THEN '7-9'
            ELSE '10-14' END AS stay_band,
       MIN(length_of_stay) AS sort_key,
       COUNT(*) AS patients,
       ROUND(100.0 * AVG(readmit_30), 1) AS readmit_rate_pct
FROM patients
GROUP BY stay_band
ORDER BY sort_key;

-- Q6. Readmission by age band and gender (descriptive only; gender is not a model input;
--     the column is named sex in the source table)
SELECT age_band, sex,
       COUNT(*) AS patients,
       ROUND(100.0 * AVG(readmit_30), 1) AS readmit_rate_pct
FROM patients
GROUP BY age_band, sex
ORDER BY age_band, sex;

-- Q7. Median length of stay, readmitted vs not (window functions; SQLite has no MEDIAN)
WITH ranked AS (
  SELECT readmit_30, length_of_stay,
         ROW_NUMBER() OVER (PARTITION BY readmit_30 ORDER BY length_of_stay) AS rn,
         COUNT(*)     OVER (PARTITION BY readmit_30)                         AS n
  FROM patients
)
SELECT readmit_30,
       AVG(length_of_stay) AS median_stay_days
FROM ranked
WHERE rn IN ((n + 1) / 2, (n + 2) / 2)
GROUP BY readmit_30;

-- Q8. Prediction: readmissions reached by calling the top 10% of test patients by model score
WITH test AS (
  SELECT readmit_30, risk_score,
         ROW_NUMBER() OVER (ORDER BY risk_score DESC) AS rank_no,
         COUNT(*) OVER () AS n,
         SUM(readmit_30) OVER () AS total_readmitted
  FROM patients
  WHERE in_test = 1
)
SELECT ROUND(0.10 * MAX(n))                                  AS calls,
       SUM(CASE WHEN rank_no <= ROUND(0.10 * n) THEN readmit_30 ELSE 0 END) AS reached_by_model,
       ROUND(0.10 * MAX(total_readmitted))                   AS expected_by_random
FROM test;

-- Q9. Prescription: risk tiers on the test set
SELECT risk_tier,
       COUNT(*) AS patients,
       SUM(readmit_30) AS readmitted,
       ROUND(100.0 * AVG(readmit_30), 1) AS readmit_rate_pct
FROM patients
WHERE in_test = 1
GROUP BY risk_tier
ORDER BY readmit_rate_pct DESC;

-- Q10. Canada: provinces ranked by readmission rate (highest first)
SELECT RANK() OVER (ORDER BY rate DESC) AS rank_no,
       province, rate, ci_low, ci_high, vs_canada
FROM cihi_province
ORDER BY rank_no;

-- Q11. Canada: year-over-year change in the national rate
SELECT year, rate,
       ROUND(rate - LAG(rate) OVER (ORDER BY year_end), 1) AS change_vs_prior_year
FROM cihi_trend
ORDER BY year_end;

