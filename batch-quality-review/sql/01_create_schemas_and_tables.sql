/* =====================================================================
   Which Batches Need Additional Quality Review?
   01  Schemas and tables  |  Microsoft SQL Server 2019+ / Azure SQL Database (T-SQL)

   Layers
     stg  raw landing tables, loaded as-is from the analysis exports (no constraints)
     dw   star schema: conformed dimensions with surrogate keys, fact tables with foreign keys
     rpt  reporting views that Power BI imports (see 04_reporting_views.sql)

   Grain
     dw.fact_batch         one row per production batch (6,497)
     dw.fact_prediction    one row per held-out batch per model (1,300 x 4)
     dw.fact_review_queue  one row per held-out batch with its risk score and action (1,300)
     dw.fact_cv_fold       one row per model per cross-validation fold (4 x 10)
   ===================================================================== */

IF SCHEMA_ID(N'stg') IS NULL EXEC (N'CREATE SCHEMA stg AUTHORIZATION dbo;');
IF SCHEMA_ID(N'dw')  IS NULL EXEC (N'CREATE SCHEMA dw  AUTHORIZATION dbo;');
IF SCHEMA_ID(N'rpt') IS NULL EXEC (N'CREATE SCHEMA rpt AUTHORIZATION dbo;');
GO

/* ---------- Drop in dependency order so the script can be re-run ---------- */
DROP TABLE IF EXISTS dw.fact_cv_fold;
DROP TABLE IF EXISTS dw.fact_review_queue;
DROP TABLE IF EXISTS dw.fact_prediction;
DROP TABLE IF EXISTS dw.fact_batch;
DROP TABLE IF EXISTS dw.dim_model;
DROP TABLE IF EXISTS dw.dim_risk_group;
DROP TABLE IF EXISTS dw.dim_quality_category;
DROP TABLE IF EXISTS dw.dim_product_type;
DROP TABLE IF EXISTS dw.etl_run_log;
DROP TABLE IF EXISTS stg.batches;
DROP TABLE IF EXISTS stg.predictions;
DROP TABLE IF EXISTS stg.review_queue;
DROP TABLE IF EXISTS stg.cv_results;
GO

/* =====================================================================
   STAGING: mirrors the CSV exports column for column. Wide types, no keys,
   so a bad file lands and is caught by the ETL checks instead of failing the load.
   ===================================================================== */
CREATE TABLE stg.batches (
    batch_id              INT,
    fixed_acidity         FLOAT,
    volatile_acidity      FLOAT,
    citric_acid           FLOAT,
    residual_sugar        FLOAT,
    chlorides             FLOAT,
    free_sulfur_dioxide   FLOAT,
    total_sulfur_dioxide  FLOAT,
    density               FLOAT,
    pH                    FLOAT,
    sulphates             FLOAT,
    alcohol               FLOAT,
    quality               INT,
    product_type          NVARCHAR(20),
    quality_category      NVARCHAR(30),
    tier                  INT,
    is_duplicate          NVARCHAR(10),      -- arrives as 'True' / 'False'
    split                 NVARCHAR(10)
);

CREATE TABLE stg.predictions (
    batch_id        INT,
    model_key       NVARCHAR(30),
    actual_tier     INT,
    predicted_tier  INT,
    prob_low        FLOAT
);

CREATE TABLE stg.review_queue (
    batch_id            INT,
    product_type        NVARCHAR(20),
    quality             INT,
    quality_category    NVARCHAR(30),
    tier                INT,
    risk_score          FLOAT,
    risk_group          NVARCHAR(20),
    recommended_action  NVARCHAR(60),
    queue_rank          INT
);

CREATE TABLE stg.cv_results (
    model       NVARCHAR(60),
    fold        INT,
    f1_macro    FLOAT,
    accuracy    FLOAT,
    low_recall  FLOAT,
    model_key   NVARCHAR(30)
);
GO

/* =====================================================================
   DIMENSIONS
   ===================================================================== */
CREATE TABLE dw.dim_product_type (
    product_type_key  TINYINT      IDENTITY(1,1) NOT NULL CONSTRAINT pk_dim_product_type PRIMARY KEY,
    product_type      NVARCHAR(20) NOT NULL CONSTRAINT uq_dim_product_type UNIQUE
);

CREATE TABLE dw.dim_quality_category (
    quality_category_key  TINYINT      NOT NULL CONSTRAINT pk_dim_quality_category PRIMARY KEY,  -- 0 Low, 1 Standard, 2 High
    quality_category      NVARCHAR(30) NOT NULL CONSTRAINT uq_dim_quality_category UNIQUE,
    score_min             TINYINT      NOT NULL,
    score_max             TINYINT      NOT NULL,
    passes_release        BIT          NOT NULL,
    sort_order            TINYINT      NOT NULL,
    CONSTRAINT ck_dim_quality_category_range CHECK (score_min <= score_max)
);

CREATE TABLE dw.dim_risk_group (
    risk_group_key      TINYINT      NOT NULL CONSTRAINT pk_dim_risk_group PRIMARY KEY,
    risk_group          NVARCHAR(20) NOT NULL CONSTRAINT uq_dim_risk_group UNIQUE,
    selection_rule      NVARCHAR(80) NOT NULL,
    recommended_action  NVARCHAR(60) NOT NULL,
    sort_order          TINYINT      NOT NULL
);

CREATE TABLE dw.dim_model (
    model_key        NVARCHAR(30)  NOT NULL CONSTRAINT pk_dim_model PRIMARY KEY,
    model_name       NVARCHAR(60)  NOT NULL CONSTRAINT uq_dim_model UNIQUE,
    class_weighting  NVARCHAR(20)  NOT NULL,
    description      NVARCHAR(200) NOT NULL,
    sort_order       TINYINT       NOT NULL
);
GO

/* =====================================================================
   FACTS
   ===================================================================== */
CREATE TABLE dw.fact_batch (
    batch_key              INT          IDENTITY(1,1) NOT NULL CONSTRAINT pk_fact_batch PRIMARY KEY,
    batch_id               INT          NOT NULL CONSTRAINT uq_fact_batch_batch_id UNIQUE,   -- natural key from the source
    product_type_key       TINYINT      NOT NULL CONSTRAINT fk_fact_batch_product_type REFERENCES dw.dim_product_type (product_type_key),
    quality_category_key   TINYINT      NOT NULL CONSTRAINT fk_fact_batch_quality_category REFERENCES dw.dim_quality_category (quality_category_key),
    quality_score          TINYINT      NOT NULL CONSTRAINT ck_fact_batch_score CHECK (quality_score BETWEEN 0 AND 10),
    fixed_acidity          DECIMAL(6,3) NOT NULL,
    volatile_acidity       DECIMAL(6,3) NOT NULL,
    citric_acid            DECIMAL(6,3) NOT NULL,
    residual_sugar         DECIMAL(7,3) NOT NULL,
    chlorides              DECIMAL(6,3) NOT NULL,
    free_sulfur_dioxide    DECIMAL(7,2) NOT NULL,
    total_sulfur_dioxide   DECIMAL(7,2) NOT NULL,
    density                DECIMAL(9,6) NOT NULL,
    ph                     DECIMAL(5,2) NOT NULL CONSTRAINT ck_fact_batch_ph CHECK (ph BETWEEN 2.5 AND 4.5),
    sulphates              DECIMAL(5,2) NOT NULL,
    alcohol                DECIMAL(6,3) NOT NULL,
    is_duplicate           BIT          NOT NULL,
    data_split             VARCHAR(5)   NOT NULL CONSTRAINT ck_fact_batch_split CHECK (data_split IN ('train', 'test'))
);
CREATE INDEX ix_fact_batch_category ON dw.fact_batch (quality_category_key) INCLUDE (alcohol, volatile_acidity);

CREATE TABLE dw.fact_prediction (
    batch_key                       INT          NOT NULL CONSTRAINT fk_fact_prediction_batch REFERENCES dw.fact_batch (batch_key),
    model_key                       NVARCHAR(30) NOT NULL CONSTRAINT fk_fact_prediction_model REFERENCES dw.dim_model (model_key),
    actual_quality_category_key     TINYINT      NOT NULL CONSTRAINT fk_fact_prediction_actual REFERENCES dw.dim_quality_category (quality_category_key),
    predicted_quality_category_key  TINYINT      NOT NULL CONSTRAINT fk_fact_prediction_predicted REFERENCES dw.dim_quality_category (quality_category_key),
    prob_low                        DECIMAL(9,5) NOT NULL CONSTRAINT ck_fact_prediction_prob CHECK (prob_low BETWEEN 0 AND 1),
    CONSTRAINT pk_fact_prediction PRIMARY KEY (batch_key, model_key)
);

CREATE TABLE dw.fact_review_queue (
    batch_key       INT          NOT NULL CONSTRAINT pk_fact_review_queue PRIMARY KEY
                                          CONSTRAINT fk_fact_review_queue_batch REFERENCES dw.fact_batch (batch_key),
    risk_group_key  TINYINT      NOT NULL CONSTRAINT fk_fact_review_queue_risk REFERENCES dw.dim_risk_group (risk_group_key),
    risk_score      DECIMAL(9,6) NOT NULL CONSTRAINT ck_fact_review_queue_score CHECK (risk_score BETWEEN 0 AND 1),
    queue_rank      INT          NOT NULL CONSTRAINT uq_fact_review_queue_rank UNIQUE
);

CREATE TABLE dw.fact_cv_fold (
    model_key   NVARCHAR(30) NOT NULL CONSTRAINT fk_fact_cv_fold_model REFERENCES dw.dim_model (model_key),
    fold        TINYINT      NOT NULL CONSTRAINT ck_fact_cv_fold_fold CHECK (fold BETWEEN 1 AND 10),
    f1_macro    DECIMAL(7,5) NOT NULL,
    accuracy    DECIMAL(7,5) NOT NULL,
    low_recall  DECIMAL(7,5) NOT NULL,
    CONSTRAINT pk_fact_cv_fold PRIMARY KEY (model_key, fold)
);

/* ---------- ETL audit log: one row per load run ---------- */
CREATE TABLE dw.etl_run_log (
    run_id         INT            IDENTITY(1,1) NOT NULL CONSTRAINT pk_etl_run_log PRIMARY KEY,
    started_at     DATETIME2(0)   NOT NULL CONSTRAINT df_etl_run_log_started DEFAULT SYSUTCDATETIME(),
    finished_at    DATETIME2(0)   NULL,
    status         VARCHAR(10)    NOT NULL CONSTRAINT df_etl_run_log_status DEFAULT 'RUNNING',
    batches_loaded INT            NULL,
    message        NVARCHAR(4000) NULL
);
GO

/* =====================================================================
   STATIC DIMENSION ROWS (business definitions, not source data)
   ===================================================================== */
INSERT INTO dw.dim_quality_category (quality_category_key, quality_category, score_min, score_max, passes_release, sort_order)
VALUES (0, N'Low Quality', 3, 4, 0, 1),
       (1, N'Standard Quality', 5, 6, 1, 2),
       (2, N'High Quality', 7, 9, 1, 3);

INSERT INTO dw.dim_risk_group (risk_group_key, risk_group, selection_rule, recommended_action, sort_order)
VALUES (1, N'High Risk',   N'Top 10% of risk scores (cut-off set on training data)', N'Additional laboratory review', 1),
       (2, N'Medium Risk', N'Next 20% of risk scores',                               N'Supervisor review',            2),
       (3, N'Low Risk',    N'Remaining 70%',                                         N'Standard release',             3);

INSERT INTO dw.dim_model (model_key, model_name, class_weighting, description, sort_order)
VALUES (N'status_quo',      N'Status quo (no model)',        N'none',     N'Treats every batch as Standard Quality', 1),
       (N'logreg',          N'Logistic Regression',          N'none',     N'Linear boundaries between categories', 2),
       (N'knn',             N'KNN (k=5)',                    N'none',     N'Copies the category of the 5 most similar batches', 3),
       (N'logreg_balanced', N'Balanced Logistic Regression', N'balanced', N'Mistakes on rare categories count more in training; used for risk scores', 4);
GO
