/* =====================================================================
   03  Transform and load: staging -> star schema  |  SQL Server 2019+ (T-SQL)

   dw.usp_load_batch_quality runs the whole load in one transaction:
     1. Data-quality gates on staging (fail fast with THROW, nothing half-loaded)
     2. Upsert the product type dimension (MERGE)
     3. Reload facts, translating natural keys to surrogate keys
     4. Post-load reconciliation, then commit and log the run

   Usage:  EXEC dw.usp_load_batch_quality;
           SELECT TOP (5) * FROM dw.etl_run_log ORDER BY run_id DESC;
   ===================================================================== */
CREATE OR ALTER PROCEDURE dw.usp_load_batch_quality
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;     -- any runtime error rolls back the whole transaction

    DECLARE @run_id INT, @rows INT, @msg NVARCHAR(4000);

    INSERT INTO dw.etl_run_log (status) VALUES ('RUNNING');
    SET @run_id = SCOPE_IDENTITY();

    BEGIN TRY
        /* ---------- 1. Data-quality gates (staging) ---------- */
        IF (SELECT COUNT(*) FROM stg.batches WHERE product_type = N'Red')   <> 1599
            THROW 50001, N'Expected 1,599 red batches in staging.', 1;
        IF (SELECT COUNT(*) FROM stg.batches WHERE product_type = N'White') <> 4898
            THROW 50002, N'Expected 4,898 white batches in staging.', 1;
        IF EXISTS (SELECT 1 FROM stg.batches
                   WHERE alcohol IS NULL OR volatile_acidity IS NULL OR density IS NULL OR pH IS NULL
                      OR chlorides IS NULL OR sulphates IS NULL OR residual_sugar IS NULL OR quality IS NULL)
            THROW 50003, N'Missing lab readings or scores in staging.', 1;
        IF EXISTS (SELECT 1 FROM stg.batches WHERE pH NOT BETWEEN 2.5 AND 4.5 OR quality NOT BETWEEN 0 AND 10)
            THROW 50004, N'Out-of-range pH or quality score in staging.', 1;
        IF EXISTS (SELECT batch_id FROM stg.batches GROUP BY batch_id HAVING COUNT(*) > 1)
            THROW 50005, N'Duplicate batch_id in staging.', 1;
        IF EXISTS (SELECT 1 FROM stg.predictions p WHERE NOT EXISTS (SELECT 1 FROM dw.dim_model m WHERE m.model_key = p.model_key))
            THROW 50006, N'Prediction rows reference an unknown model.', 1;
        IF EXISTS (SELECT 1 FROM stg.review_queue q WHERE NOT EXISTS (SELECT 1 FROM dw.dim_risk_group r WHERE r.risk_group = q.risk_group))
            THROW 50007, N'Review queue rows reference an unknown risk group.', 1;

        BEGIN TRANSACTION;

        /* ---------- 2. Dimensions ---------- */
        MERGE dw.dim_product_type AS tgt
        USING (SELECT DISTINCT product_type FROM stg.batches) AS src
           ON tgt.product_type = src.product_type
        WHEN NOT MATCHED BY TARGET THEN INSERT (product_type) VALUES (src.product_type);

        /* ---------- 3. Facts (full reload; children first) ---------- */
        DELETE FROM dw.fact_cv_fold;
        DELETE FROM dw.fact_review_queue;
        DELETE FROM dw.fact_prediction;
        DELETE FROM dw.fact_batch;

        INSERT INTO dw.fact_batch (batch_id, product_type_key, quality_category_key, quality_score,
            fixed_acidity, volatile_acidity, citric_acid, residual_sugar, chlorides, free_sulfur_dioxide,
            total_sulfur_dioxide, density, ph, sulphates, alcohol, is_duplicate, data_split)
        SELECT s.batch_id,
               pt.product_type_key,
               qc.quality_category_key,                      -- category derived from the score, not trusted from the file
               s.quality,
               s.fixed_acidity, s.volatile_acidity, s.citric_acid, s.residual_sugar, s.chlorides, s.free_sulfur_dioxide,
               s.total_sulfur_dioxide, s.density, s.pH, s.sulphates, s.alcohol,
               CASE WHEN s.is_duplicate IN (N'True', N'1') THEN 1 ELSE 0 END,
               LOWER(s.split)
        FROM stg.batches AS s
        JOIN dw.dim_product_type     AS pt ON pt.product_type = s.product_type
        JOIN dw.dim_quality_category AS qc ON s.quality BETWEEN qc.score_min AND qc.score_max;
        SET @rows = @@ROWCOUNT;

        INSERT INTO dw.fact_prediction (batch_key, model_key, actual_quality_category_key, predicted_quality_category_key, prob_low)
        SELECT b.batch_key, p.model_key, p.actual_tier, p.predicted_tier, p.prob_low
        FROM stg.predictions AS p
        JOIN dw.fact_batch   AS b ON b.batch_id = p.batch_id;

        INSERT INTO dw.fact_review_queue (batch_key, risk_group_key, risk_score, queue_rank)
        SELECT b.batch_key, r.risk_group_key, CAST(q.risk_score AS DECIMAL(9,6)), q.queue_rank
        FROM stg.review_queue AS q
        JOIN dw.fact_batch     AS b ON b.batch_id = q.batch_id
        JOIN dw.dim_risk_group AS r ON r.risk_group = q.risk_group;

        INSERT INTO dw.fact_cv_fold (model_key, fold, f1_macro, accuracy, low_recall)
        SELECT model_key, fold, f1_macro, accuracy, low_recall
        FROM stg.cv_results;

        /* ---------- 4. Reconciliation: facts must match staging ---------- */
        IF @rows <> (SELECT COUNT(*) FROM stg.batches)
            THROW 50010, N'fact_batch row count does not match staging (a dimension lookup failed).', 1;
        IF (SELECT COUNT(*) FROM dw.fact_prediction) <> (SELECT COUNT(*) FROM stg.predictions)
            THROW 50011, N'fact_prediction row count does not match staging.', 1;
        IF (SELECT COUNT(*) FROM dw.fact_review_queue) <> (SELECT COUNT(*) FROM stg.review_queue)
            THROW 50012, N'fact_review_queue row count does not match staging.', 1;
        IF EXISTS (SELECT 1 FROM dw.fact_review_queue rq JOIN dw.fact_batch b ON b.batch_key = rq.batch_key WHERE b.data_split <> 'test')
            THROW 50013, N'Review queue contains training batches (leakage).', 1;
        IF EXISTS (SELECT 1 FROM stg.batches s JOIN dw.fact_batch b ON b.batch_id = s.batch_id
                   WHERE s.tier <> b.quality_category_key)
            THROW 50014, N'Derived quality category disagrees with the analysis export.', 1;

        COMMIT TRANSACTION;

        UPDATE dw.etl_run_log
           SET finished_at = SYSUTCDATETIME(), status = 'SUCCESS', batches_loaded = @rows,
               message = CONCAT(N'Loaded ', @rows, N' batches, ',
                                (SELECT COUNT(*) FROM dw.fact_prediction), N' predictions, ',
                                (SELECT COUNT(*) FROM dw.fact_review_queue), N' queue rows.')
         WHERE run_id = @run_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        SET @msg = CONCAT(N'Error ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
        UPDATE dw.etl_run_log SET finished_at = SYSUTCDATETIME(), status = 'FAILED', message = @msg WHERE run_id = @run_id;
        THROW;
    END CATCH
END;
GO
