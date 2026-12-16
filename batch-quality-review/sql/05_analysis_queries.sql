/* =====================================================================
   05  Analysis queries  |  SQL Server 2019+ / Azure SQL Database (T-SQL)

   Each query states the business question, the SQL technique it uses and
   how to read the result. All run against the dw star schema after
   EXEC dw.usp_load_batch_quality.
   ===================================================================== */

-- name: q01_data_validation
/* Business question: can we trust the data before acting on it?
   Technique: scalar subqueries returning one pass/fail flag per rule (1 = pass).
   Read it: any 0 means stop; the ETL procedure enforces the same rules with THROW. */
SELECT
    CASE WHEN (SELECT COUNT(*) FROM dw.fact_batch b JOIN dw.dim_product_type t ON t.product_type_key = b.product_type_key WHERE t.product_type = N'Red')   = 1599 THEN 1 ELSE 0 END AS red_rows_ok,
    CASE WHEN (SELECT COUNT(*) FROM dw.fact_batch b JOIN dw.dim_product_type t ON t.product_type_key = b.product_type_key WHERE t.product_type = N'White') = 4898 THEN 1 ELSE 0 END AS white_rows_ok,
    CASE WHEN NOT EXISTS (SELECT 1 FROM dw.fact_batch WHERE ph NOT BETWEEN 2.5 AND 4.5) THEN 1 ELSE 0 END AS ph_range_ok,
    CASE WHEN NOT EXISTS (SELECT 1 FROM dw.fact_review_queue rq JOIN dw.fact_batch b ON b.batch_key = rq.batch_key WHERE b.data_split <> 'test') THEN 1 ELSE 0 END AS no_leakage_ok;

-- name: q02_repeated_profiles
/* Business question: how much of the data repeats the same lab profile?
   Technique: conditional aggregation.
   Read it: about 18% repeat; they are flagged, not deleted, and the notebook re-tests without them. */
SELECT COUNT(*)                                                   AS batches,
       SUM(CAST(is_duplicate AS INT))                             AS repeated_profiles,
       CAST(100.0 * SUM(CAST(is_duplicate AS INT)) / COUNT(*) AS DECIMAL(5,1)) AS repeated_pct
FROM dw.fact_batch;

-- name: q03_headline_kpis
/* Business question (descriptive): the executive overview in one row.
   Technique: aggregation joined to the category dimension's business rule (passes_release).
   Read it: average score 5.82, pass rate 96.2%, 246 low-quality batches. */
SELECT COUNT(*)                                                                 AS total_batches,
       CAST(AVG(CAST(b.quality_score AS DECIMAL(5,2))) AS DECIMAL(4,2))         AS avg_quality_score,
       SUM(CASE WHEN q.quality_category = N'Low Quality'  THEN 1 ELSE 0 END)    AS low_quality_batches,
       SUM(CASE WHEN q.quality_category = N'High Quality' THEN 1 ELSE 0 END)    AS high_quality_batches,
       CAST(100.0 * SUM(CAST(q.passes_release AS INT)) / COUNT(*) AS DECIMAL(5,1)) AS pass_rate_pct
FROM dw.fact_batch AS b
JOIN dw.dim_quality_category AS q ON q.quality_category_key = b.quality_category_key;

-- name: q04_quality_distribution
/* Business question: what does quality look like across categories?
   Technique: window aggregate SUM() OVER () for the share without a second query.
   Read it: Low Quality is 3.8% of batches, so review effort must be targeted. */
SELECT q.quality_category,
       COUNT(*)                                                       AS batches,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,1))  AS share_pct,
       CAST(AVG(CAST(b.quality_score AS DECIMAL(5,2))) AS DECIMAL(4,2)) AS avg_score
FROM dw.fact_batch AS b
JOIN dw.dim_quality_category AS q ON q.quality_category_key = b.quality_category_key
GROUP BY q.quality_category, q.sort_order
ORDER BY q.sort_order;

-- name: q05_quality_by_product_type
/* Business question: do red and white batches carry different quality risk?
   Technique: GROUP BY on a dimension attribute with conditional rates.
   Read it: similar low-quality rates (~4%); white has more high-quality batches. */
SELECT t.product_type,
       COUNT(*)                                                                                   AS batches,
       CAST(AVG(CAST(b.quality_score AS DECIMAL(5,2))) AS DECIMAL(4,2))                            AS avg_score,
       CAST(100.0 * SUM(CASE WHEN b.quality_category_key = 0 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,1)) AS low_rate_pct,
       CAST(100.0 * SUM(CASE WHEN b.quality_category_key = 2 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,1)) AS high_rate_pct
FROM dw.fact_batch AS b
JOIN dw.dim_product_type AS t ON t.product_type_key = b.product_type_key
GROUP BY t.product_type
ORDER BY t.product_type;

-- name: q06_high_vs_low_profile
/* Business question (diagnostic): what is different about high- and low-quality batches?
   Technique: GROUP BY category with AVG for each reading.
   Read it: compare across rows; q07 ranks the gaps on a common scale. */
SELECT q.quality_category, COUNT(*) AS batches,
       CAST(AVG(b.alcohol) AS DECIMAL(6,2))             AS alcohol,
       CAST(AVG(b.volatile_acidity) AS DECIMAL(6,3))    AS volatile_acidity,
       CAST(AVG(b.density) AS DECIMAL(8,4))             AS density,
       CAST(AVG(b.chlorides) AS DECIMAL(6,3))           AS chlorides,
       CAST(AVG(b.free_sulfur_dioxide) AS DECIMAL(6,1)) AS free_sulfur_dioxide,
       CAST(AVG(b.citric_acid) AS DECIMAL(6,3))         AS citric_acid,
       CAST(AVG(b.sulphates) AS DECIMAL(6,3))           AS sulphates
FROM dw.fact_batch AS b
JOIN dw.dim_quality_category AS q ON q.quality_category_key = b.quality_category_key
GROUP BY q.quality_category, q.sort_order
ORDER BY q.sort_order;

-- name: q07_key_quality_factors
/* Business question: which lab readings separate high- from low-quality batches most?
   Technique: CROSS APPLY (VALUES ...) unpivots 11 readings into rows; STDEV gives a common
   scale; RANK() orders the gaps. Associations only, not causes.
   Read it: volatile acidity and alcohol lead (about one standard deviation apart). */
WITH long_form AS (
    SELECT b.quality_category_key, r.reading, r.reading_value
    FROM dw.fact_batch AS b
    CROSS APPLY (VALUES
        (N'alcohol',              CAST(b.alcohol AS FLOAT)),
        (N'volatile_acidity',     CAST(b.volatile_acidity AS FLOAT)),
        (N'density',              CAST(b.density AS FLOAT)),
        (N'chlorides',            CAST(b.chlorides AS FLOAT)),
        (N'free_sulfur_dioxide',  CAST(b.free_sulfur_dioxide AS FLOAT)),
        (N'citric_acid',          CAST(b.citric_acid AS FLOAT)),
        (N'sulphates',            CAST(b.sulphates AS FLOAT)),
        (N'fixed_acidity',        CAST(b.fixed_acidity AS FLOAT)),
        (N'residual_sugar',       CAST(b.residual_sugar AS FLOAT)),
        (N'total_sulfur_dioxide', CAST(b.total_sulfur_dioxide AS FLOAT)),
        (N'ph',                   CAST(b.ph AS FLOAT))
    ) AS r (reading, reading_value)
),
stats AS (
    SELECT reading,
           AVG(CASE WHEN quality_category_key = 0 THEN reading_value END) AS low_mean,
           AVG(CASE WHEN quality_category_key = 2 THEN reading_value END) AS high_mean,
           STDEV(reading_value)                                          AS sd
    FROM long_form
    GROUP BY reading
)
SELECT reading,
       CAST(low_mean  AS DECIMAL(10,3)) AS low_mean,
       CAST(high_mean AS DECIMAL(10,3)) AS high_mean,
       CAST((high_mean - low_mean) / sd AS DECIMAL(6,2)) AS gap_sd_units,
       RANK() OVER (ORDER BY ABS((high_mean - low_mean) / sd) DESC) AS gap_rank
FROM stats
ORDER BY gap_rank;

-- name: q08_top_quality_batches
/* Business question: what do the very best batches look like within each product type?
   Technique: ROW_NUMBER() partitioned by product type; TOP-N per group.
   Read it: the benchmark profile the quality team aims for. */
WITH ranked AS (
    SELECT t.product_type, b.batch_id, b.quality_score, b.alcohol, b.volatile_acidity, b.density,
           ROW_NUMBER() OVER (PARTITION BY t.product_type ORDER BY b.quality_score DESC, b.alcohol DESC, b.batch_id) AS rank_in_type
    FROM dw.fact_batch AS b
    JOIN dw.dim_product_type AS t ON t.product_type_key = b.product_type_key
)
SELECT product_type, batch_id, quality_score, alcohol, volatile_acidity, density, rank_in_type
FROM ranked
WHERE rank_in_type <= 3
ORDER BY product_type, rank_in_type;

-- name: q09_risk_segmentation
/* Business question (prescriptive): do all batches need the same level of review?
   Technique: star join fact -> two dimensions; windowed share of the total.
   Read it: High Risk (9.5% of batches) holds 44.9% of low-quality batches at 17.7%. */
SELECT r.risk_group, r.recommended_action,
       COUNT(*)                                                                   AS batches,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,1))              AS share_of_batches_pct,
       SUM(CASE WHEN b.quality_category_key = 0 THEN 1 ELSE 0 END)                AS low_quality_batches,
       CAST(100.0 * SUM(CASE WHEN b.quality_category_key = 0 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,1)) AS low_quality_rate_pct,
       CAST(100.0 * SUM(CASE WHEN b.quality_category_key = 0 THEN 1 ELSE 0 END)
            / SUM(SUM(CASE WHEN b.quality_category_key = 0 THEN 1 ELSE 0 END)) OVER () AS DECIMAL(5,1)) AS share_of_all_low_pct
FROM dw.fact_review_queue AS rq
JOIN dw.fact_batch        AS b ON b.batch_key = rq.batch_key
JOIN dw.dim_risk_group    AS r ON r.risk_group_key = rq.risk_group_key
GROUP BY r.risk_group, r.recommended_action, r.sort_order
ORDER BY r.sort_order;

-- name: q10_review_queue
/* Business question: in what order should the team review, and what does each review buy?
   Technique: running total with SUM() OVER (ORDER BY ... ROWS UNBOUNDED PRECEDING); TOP (15).
   Read it: cumulative low-quality batches found as the team works down the queue. */
SELECT TOP (15)
       rq.queue_rank, b.batch_id, t.product_type, r.risk_group, r.recommended_action,
       CAST(rq.risk_score AS DECIMAL(5,3))                                   AS risk_score,
       CASE WHEN b.quality_category_key = 0 THEN 1 ELSE 0 END                AS is_low_quality,
       SUM(CASE WHEN b.quality_category_key = 0 THEN 1 ELSE 0 END)
           OVER (ORDER BY rq.queue_rank ROWS UNBOUNDED PRECEDING)            AS cumulative_low_found
FROM dw.fact_review_queue AS rq
JOIN dw.fact_batch        AS b ON b.batch_key = rq.batch_key
JOIN dw.dim_product_type  AS t ON t.product_type_key = b.product_type_key
JOIN dw.dim_risk_group    AS r ON r.risk_group_key = rq.risk_group_key
ORDER BY rq.queue_rank;

-- name: q11_capacity_curve
/* Business question: if capacity allows reviewing X% of batches, how many problems are found?
   Technique: reads the rpt.capacity_curve view (running totals joined to capacity steps).
   Read it: reviewing 10% finds 45% of low-quality batches; random review would find 10%. */
SELECT capacity_pct, batches_reviewed, low_found, risk_ranked_pct, random_pct
FROM rpt.capacity_curve
WHERE capacity_pct IN (5, 10, 20, 30, 50)
ORDER BY capacity_pct;

-- name: q12_model_scorecard
/* Business question (predictive): can quality risk be identified before release?
   Technique: reads rpt.model_scorecard (conditional aggregation over raw predictions).
   Read it: accuracy hides the problem; compare low-quality batches caught vs shipped. */
SELECT model_name, CAST(100 * accuracy AS DECIMAL(5,1)) AS accuracy_pct,
       low_caught, low_shipped, false_alarms,
       CAST(1.0 * (low_caught + false_alarms) / NULLIF(low_caught, 0) AS DECIMAL(5,1)) AS reviews_per_defect
FROM rpt.model_scorecard
ORDER BY low_caught DESC, sort_order;

-- name: q13_review_plan_cost
/* Business question: when does a review programme pay off?
   Technique: CROSS JOIN of plans and cost scenarios; RANK() per scenario.
   Read it: one review = 1 unit; a shipped low-quality batch = ratio units (an assumption, not data).
   Reviewing High Risk wins from a ratio of about 6; adding Medium Risk wins from about 30. */
WITH base AS (
    SELECT rq.risk_group_key, CASE WHEN b.quality_category_key = 0 THEN 1 ELSE 0 END AS is_low
    FROM dw.fact_review_queue AS rq
    JOIN dw.fact_batch AS b ON b.batch_key = rq.batch_key
),
plans AS (
    SELECT N'Release all (no review)' AS review_plan, 0 AS reviewed, SUM(is_low) AS shipped FROM base
    UNION ALL
    SELECT N'Review High Risk', SUM(CASE WHEN risk_group_key = 1 THEN 1 ELSE 0 END),
           SUM(CASE WHEN risk_group_key <> 1 AND is_low = 1 THEN 1 ELSE 0 END) FROM base
    UNION ALL
    SELECT N'Review High + Medium Risk', SUM(CASE WHEN risk_group_key IN (1, 2) THEN 1 ELSE 0 END),
           SUM(CASE WHEN risk_group_key = 3 AND is_low = 1 THEN 1 ELSE 0 END) FROM base
),
ratios AS (
    SELECT v.ratio FROM (VALUES (5), (10), (20), (50)) AS v (ratio)
)
SELECT r.ratio AS shipped_defect_cost,
       p.review_plan,
       p.reviewed + p.shipped * r.ratio AS total_cost,
       RANK() OVER (PARTITION BY r.ratio ORDER BY p.reviewed + p.shipped * r.ratio) AS cost_rank
FROM ratios AS r
CROSS JOIN plans AS p
ORDER BY r.ratio, cost_rank;
