/* =====================================================================
   04  Reporting views for Power BI  |  SQL Server 2019+ (T-SQL)

   Power BI imports these views, not the dw tables, so the report is insulated
   from storage changes: columns get business-friendly names, keys stay for
   relationships, and every view keeps the star-schema grain of its table.
   ===================================================================== */

CREATE OR ALTER VIEW rpt.dim_product_type AS
SELECT product_type_key, product_type
FROM dw.dim_product_type;
GO

CREATE OR ALTER VIEW rpt.dim_quality_category AS
SELECT quality_category_key, quality_category,
       CONCAT(score_min, N'-', score_max) AS score_range,
       passes_release, sort_order
FROM dw.dim_quality_category;
GO

CREATE OR ALTER VIEW rpt.dim_risk_group AS
SELECT risk_group_key, risk_group, selection_rule, recommended_action, sort_order
FROM dw.dim_risk_group;
GO

CREATE OR ALTER VIEW rpt.dim_model AS
SELECT model_key, model_name, class_weighting, description, sort_order
FROM dw.dim_model;
GO

CREATE OR ALTER VIEW rpt.fact_batch AS
SELECT batch_key, batch_id, product_type_key, quality_category_key, quality_score,
       fixed_acidity, volatile_acidity, citric_acid, residual_sugar, chlorides,
       free_sulfur_dioxide, total_sulfur_dioxide, density, ph, sulphates, alcohol,
       is_duplicate, data_split
FROM dw.fact_batch;
GO

CREATE OR ALTER VIEW rpt.fact_prediction AS
SELECT batch_key, model_key, actual_quality_category_key, predicted_quality_category_key, prob_low,
       CASE WHEN actual_quality_category_key = predicted_quality_category_key THEN 1 ELSE 0 END AS is_correct
FROM dw.fact_prediction;
GO

CREATE OR ALTER VIEW rpt.fact_review_queue AS
SELECT rq.batch_key, rq.risk_group_key, rq.risk_score, rq.queue_rank,
       CASE WHEN b.quality_category_key = 0 THEN 1 ELSE 0 END AS is_low_quality
FROM dw.fact_review_queue AS rq
JOIN dw.fact_batch        AS b ON b.batch_key = rq.batch_key;
GO

/* Capacity curve: share of low-quality batches found when the team reviews the top X% of the queue. */
CREATE OR ALTER VIEW rpt.capacity_curve AS
WITH ranked AS (
    SELECT rq.queue_rank,
           SUM(CASE WHEN b.quality_category_key = 0 THEN 1 ELSE 0 END)
               OVER (ORDER BY rq.queue_rank ROWS UNBOUNDED PRECEDING)               AS cumulative_low,
           COUNT(*) OVER ()                                                          AS total_batches,
           SUM(CASE WHEN b.quality_category_key = 0 THEN 1 ELSE 0 END) OVER ()       AS total_low
    FROM dw.fact_review_queue AS rq
    JOIN dw.fact_batch        AS b ON b.batch_key = rq.batch_key
),
capacity (capacity_pct) AS (
    SELECT v.capacity_pct
    FROM (VALUES (5),(10),(15),(20),(25),(30),(35),(40),(45),(50),(55),(60),(65),(70),(75),(80),(85),(90),(95),(100)) AS v (capacity_pct)
)
SELECT c.capacity_pct,
       r.queue_rank                                                AS batches_reviewed,
       r.cumulative_low                                            AS low_found,
       CAST(100.0 * r.cumulative_low / r.total_low AS DECIMAL(5,1)) AS risk_ranked_pct,
       CAST(c.capacity_pct AS DECIMAL(5,1))                        AS random_pct
FROM capacity AS c
JOIN ranked   AS r ON r.queue_rank = CAST(ROUND(r.total_batches * c.capacity_pct / 100.0, 0) AS INT);
GO

/* Model scorecard on the held-out batches, computed from raw predictions. */
CREATE OR ALTER VIEW rpt.model_scorecard AS
WITH c AS (
    SELECT model_key,
           COUNT(*)                                                                             AS test_batches,
           SUM(CASE WHEN actual_quality_category_key = predicted_quality_category_key THEN 1 ELSE 0 END) AS correct,
           SUM(CASE WHEN actual_quality_category_key = 0 THEN 1 ELSE 0 END)                    AS low_total,
           SUM(CASE WHEN actual_quality_category_key = 0 AND predicted_quality_category_key = 0 THEN 1 ELSE 0 END) AS low_caught,
           SUM(CASE WHEN predicted_quality_category_key = 0 THEN 1 ELSE 0 END)                 AS flagged_low
    FROM dw.fact_prediction
    GROUP BY model_key
)
SELECT m.model_key, m.model_name, m.sort_order,
       CAST(1.0 * c.correct / c.test_batches AS DECIMAL(9,6))                  AS accuracy,
       c.low_caught,
       c.low_total - c.low_caught                                              AS low_shipped,
       c.flagged_low - c.low_caught                                            AS false_alarms,
       CAST(1.0 * c.low_caught / NULLIF(c.flagged_low, 0) AS DECIMAL(9,6))     AS precision_low,
       CAST(1.0 * c.low_caught / NULLIF(c.low_total, 0)   AS DECIMAL(9,6))     AS recall_low
FROM c
JOIN dw.dim_model AS m ON m.model_key = c.model_key;
GO
