-- =====================================================================
-- Which Batches Need Additional Quality Review?  |  Analysis queries (SQLite)
-- Each query states the business question it answers and how to read it.
-- Every KPI is recomputed from raw rows and checked against Python by load_and_verify.py.
-- =====================================================================

-- name: dq_validation
-- Business question: can we trust the data before we act on it?
-- Read it: every check should return 1 (pass). A 0 stops the analysis.
SELECT
    (SELECT COUNT(*) FROM fact_batch WHERE product_type_key = 1) = 1599            AS red_rows_ok,
    (SELECT COUNT(*) FROM fact_batch WHERE product_type_key = 2) = 4898            AS white_rows_ok,
    (SELECT COUNT(*) FROM fact_batch
       WHERE alcohol IS NULL OR volatile_acidity IS NULL OR density IS NULL OR ph IS NULL
          OR chlorides IS NULL OR sulphates IS NULL OR residual_sugar IS NULL) = 0 AS no_missing_ok,
    (SELECT COUNT(*) FROM fact_batch WHERE ph NOT BETWEEN 2.5 AND 4.5) = 0         AS ph_range_ok,
    (SELECT COUNT(*) FROM fact_prediction p LEFT JOIN fact_batch b USING (batch_id)
       WHERE b.batch_id IS NULL OR b.split <> 'test') = 0                           AS predictions_link_ok;

-- name: dq_duplicates
-- Business question: how much of the data repeats the same lab profile?
-- Read it: repeats are flagged, not deleted; the notebook re-tests without them.
SELECT COUNT(*) AS batches, SUM(is_duplicate) AS repeated_profiles,
       ROUND(100.0 * SUM(is_duplicate) / COUNT(*), 1) AS repeated_pct
FROM fact_batch;

-- name: quality_distribution
-- Business question (descriptive): what does quality look like today?
-- Read it: Low Quality is rare (3.8%), so review effort must be targeted, not spread evenly.
SELECT q.quality_category,
       COUNT(*)                                            AS batches,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)  AS share_pct,
       ROUND(AVG(b.quality_score), 2)                      AS avg_score
FROM fact_batch b JOIN dim_quality_category q USING (tier_key)
GROUP BY q.tier_key ORDER BY q.tier_key;

-- name: headline_kpis
-- Business question: the executive overview in one row.
SELECT COUNT(*)                                                     AS total_batches,
       ROUND(AVG(quality_score), 2)                                 AS avg_quality_score,
       SUM(tier_key = 0)                                            AS low_quality_batches,
       SUM(tier_key = 2)                                            AS high_quality_batches,
       ROUND(100.0 * SUM(tier_key > 0) / COUNT(*), 1)               AS pass_rate_pct
FROM fact_batch;

-- name: quality_by_product_type
-- Business question: do red and white batches carry different quality risk?
-- Read it: both have similar Low Quality rates (~4%); white has more High Quality batches.
SELECT t.product_type,
       COUNT(*)                                          AS batches,
       ROUND(AVG(b.quality_score), 2)                    AS avg_score,
       ROUND(100.0 * SUM(b.tier_key = 0) / COUNT(*), 1)  AS low_rate_pct,
       ROUND(100.0 * SUM(b.tier_key = 2) / COUNT(*), 1)  AS high_rate_pct
FROM fact_batch b JOIN dim_product_type t USING (product_type_key)
GROUP BY t.product_type;

-- name: high_vs_low_profile
-- Business question (diagnostic): what is different about high- and low-quality batches?
-- Read it: compare columns side by side; the next query ranks the gaps.
SELECT q.quality_category, COUNT(*) AS batches,
       ROUND(AVG(alcohol), 2) AS alcohol, ROUND(AVG(volatile_acidity), 3) AS volatile_acidity,
       ROUND(AVG(density), 4) AS density, ROUND(AVG(chlorides), 3) AS chlorides,
       ROUND(AVG(free_sulfur_dioxide), 1) AS free_so2, ROUND(AVG(citric_acid), 3) AS citric_acid,
       ROUND(AVG(sulphates), 3) AS sulphates
FROM fact_batch b JOIN dim_quality_category q USING (tier_key)
GROUP BY q.tier_key ORDER BY q.tier_key;

-- name: key_quality_factors
-- Business question: which lab readings separate high- from low-quality batches most?
-- Read it: gap in standard-deviation units, so readings on different scales compare fairly.
-- Associations only; they do not show that changing a reading changes quality.
WITH long AS (
    SELECT tier_key, 'alcohol' AS reading, alcohol AS v FROM fact_batch
    UNION ALL SELECT tier_key, 'volatile_acidity', volatile_acidity FROM fact_batch
    UNION ALL SELECT tier_key, 'density', density FROM fact_batch
    UNION ALL SELECT tier_key, 'chlorides', chlorides FROM fact_batch
    UNION ALL SELECT tier_key, 'free_sulfur_dioxide', free_sulfur_dioxide FROM fact_batch
    UNION ALL SELECT tier_key, 'citric_acid', citric_acid FROM fact_batch
    UNION ALL SELECT tier_key, 'sulphates', sulphates FROM fact_batch
    UNION ALL SELECT tier_key, 'fixed_acidity', fixed_acidity FROM fact_batch
    UNION ALL SELECT tier_key, 'residual_sugar', residual_sugar FROM fact_batch
    UNION ALL SELECT tier_key, 'total_sulfur_dioxide', total_sulfur_dioxide FROM fact_batch
    UNION ALL SELECT tier_key, 'ph', ph FROM fact_batch
),
stats AS (
    SELECT reading,
           AVG(CASE WHEN tier_key = 0 THEN v END)        AS low_mean,
           AVG(CASE WHEN tier_key = 2 THEN v END)        AS high_mean,
           SQRT(SUM((v - m) * (v - m)) / (COUNT(*) - 1)) AS sd
    FROM long JOIN (SELECT reading AS r, AVG(v) AS m FROM long GROUP BY reading) ON r = reading
    GROUP BY reading
)
SELECT reading, ROUND(low_mean, 3) AS low_mean, ROUND(high_mean, 3) AS high_mean,
       ROUND((high_mean - low_mean) / sd, 2) AS gap_sd_units,
       RANK() OVER (ORDER BY ABS((high_mean - low_mean) / sd) DESC) AS rank
FROM stats ORDER BY rank;

-- name: top_quality_batches
-- Business question: what do the very best batches look like within each product type?
-- Read it: the top 3 by score (ties broken by alcohol) per type, as a benchmark profile.
SELECT * FROM (
    SELECT t.product_type, b.batch_id, b.quality_score, b.alcohol, b.volatile_acidity, b.density,
           ROW_NUMBER() OVER (PARTITION BY t.product_type ORDER BY b.quality_score DESC, b.alcohol DESC) AS rank_in_type
    FROM fact_batch b JOIN dim_product_type t USING (product_type_key)
) WHERE rank_in_type <= 3;

-- name: risk_segmentation
-- Business question (prescriptive): do all batches need the same level of review?
-- Read it: the High Risk group concentrates low-quality batches at several times the average rate.
SELECT r.risk_group, r.recommended_action,
       COUNT(*)                                              AS batches,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)    AS share_of_batches_pct,
       SUM(b.tier_key = 0)                                   AS low_quality_batches,
       ROUND(100.0 * SUM(b.tier_key = 0) / COUNT(*), 1)      AS low_quality_rate_pct,
       ROUND(100.0 * SUM(b.tier_key = 0) / SUM(SUM(b.tier_key = 0)) OVER (), 1) AS share_of_all_low_pct,
       ROUND(AVG(b.quality_score), 2)                        AS avg_score
FROM fact_review_queue q
JOIN fact_batch b USING (batch_id)
JOIN dim_risk_group r USING (risk_group)
GROUP BY r.risk_group ORDER BY r.risk_order;

-- name: review_queue
-- Business question: in what order should the quality team review batches, and what does each extra review buy?
-- Read it: cumulative low-quality batches found as the team works down the queue (first 15 rows shown).
WITH ordered AS (
    SELECT q.queue_rank, q.batch_id, t.product_type, q.risk_group, r.recommended_action,
           ROUND(q.risk_score, 3) AS risk_score, b.tier_key = 0 AS is_low_quality
    FROM fact_review_queue q
    JOIN fact_batch b USING (batch_id)
    JOIN dim_product_type t USING (product_type_key)
    JOIN dim_risk_group r USING (risk_group)
)
SELECT queue_rank, batch_id, product_type, risk_group, recommended_action, risk_score, is_low_quality,
       SUM(is_low_quality) OVER (ORDER BY queue_rank) AS cumulative_low_found
FROM ordered ORDER BY queue_rank LIMIT 15;

-- name: capacity_curve
-- Business question: if capacity allows reviewing X% of batches, how many low-quality batches are found?
-- Read it: compare low_found_pct with capacity_pct (what random selection would find).
WITH ranked AS (
    SELECT q.queue_rank, b.tier_key = 0 AS is_low,
           SUM(b.tier_key = 0) OVER (ORDER BY q.queue_rank) AS cum_low,
           COUNT(*) OVER () AS n, SUM(b.tier_key = 0) OVER () AS total_low
    FROM fact_review_queue q JOIN fact_batch b USING (batch_id)
),
caps(capacity_pct) AS (VALUES (5), (10), (20), (30), (50))
SELECT c.capacity_pct,
       CAST(ROUND(r.n * c.capacity_pct / 100.0) AS INTEGER) AS batches_reviewed,
       r.cum_low                                             AS low_found,
       ROUND(100.0 * r.cum_low / r.total_low, 1)             AS low_found_pct
FROM caps c JOIN ranked r ON r.queue_rank = CAST(ROUND(r.n * c.capacity_pct / 100.0) AS INTEGER)
ORDER BY c.capacity_pct;

-- name: model_kpis
-- Business question (predictive): can quality risk be identified before release?
-- Read it: accuracy hides the problem; look at low-quality batches caught vs shipped.
WITH c AS (
    SELECT model_key, COUNT(*) AS n,
           SUM(actual_tier_key = predicted_tier_key)            AS correct,
           SUM(actual_tier_key = 0)                             AS low_total,
           SUM(actual_tier_key = 0 AND predicted_tier_key = 0)  AS caught,
           SUM(predicted_tier_key = 0)                          AS flagged
    FROM fact_prediction GROUP BY model_key
)
SELECT m.model_name, ROUND(100.0 * correct / n, 1) AS accuracy_pct,
       caught AS low_caught, low_total - caught AS low_shipped, flagged - caught AS false_alarms,
       CASE WHEN caught > 0 THEN ROUND(1.0 * flagged / caught, 1) END AS reviews_per_defect
FROM c JOIN dim_model m USING (model_key)
ORDER BY caught DESC;

-- name: review_plan_cost
-- Business question: when does a review programme pay off?
-- Read it: one review = 1 unit; a shipped low-quality batch = ratio units (an assumption, not data).
WITH ratios(ratio) AS (VALUES (5), (10), (20), (50)),
plans AS (
    SELECT 'Release all (no review)' AS plan, 0 AS reviewed, SUM(b.tier_key = 0) AS shipped
    FROM fact_review_queue q JOIN fact_batch b USING (batch_id)
    UNION ALL
    SELECT 'Review High Risk', SUM(q.risk_group = 'High Risk'), SUM(q.risk_group <> 'High Risk' AND b.tier_key = 0)
    FROM fact_review_queue q JOIN fact_batch b USING (batch_id)
    UNION ALL
    SELECT 'Review High + Medium Risk', SUM(q.risk_group <> 'Low Risk'), SUM(q.risk_group = 'Low Risk' AND b.tier_key = 0)
    FROM fact_review_queue q JOIN fact_batch b USING (batch_id)
)
SELECT r.ratio AS shipped_defect_cost, p.plan, p.reviewed + p.shipped * r.ratio AS total_cost,
       RANK() OVER (PARTITION BY r.ratio ORDER BY p.reviewed + p.shipped * r.ratio) AS cost_rank
FROM ratios r CROSS JOIN plans p ORDER BY r.ratio, cost_rank;
