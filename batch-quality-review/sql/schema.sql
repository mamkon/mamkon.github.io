-- =====================================================================
-- Which Batches Need Additional Quality Review?  |  Star schema (SQLite)
-- Grain: fact_batch = one production batch; fact_prediction = batch x model;
--        fact_review_queue = one held-out batch with its risk score and action.
-- =====================================================================

DROP TABLE IF EXISTS fact_review_queue;
DROP TABLE IF EXISTS fact_prediction;
DROP TABLE IF EXISTS fact_cv_fold;
DROP TABLE IF EXISTS fact_batch;
DROP TABLE IF EXISTS dim_risk_group;
DROP TABLE IF EXISTS dim_model;
DROP TABLE IF EXISTS dim_quality_category;
DROP TABLE IF EXISTS dim_product_type;

CREATE TABLE dim_product_type (
    product_type_key INTEGER PRIMARY KEY,
    product_type     TEXT NOT NULL UNIQUE               -- 'Red' or 'White'
);

CREATE TABLE dim_quality_category (
    tier_key         INTEGER PRIMARY KEY,               -- 0 Low, 1 Standard, 2 High
    quality_category TEXT NOT NULL,
    score_min        INTEGER NOT NULL,
    score_max        INTEGER NOT NULL,
    passes_release   INTEGER NOT NULL                   -- 1 if score >= 5
);

CREATE TABLE dim_risk_group (
    risk_group         TEXT PRIMARY KEY,
    risk_order         INTEGER NOT NULL,
    rule               TEXT NOT NULL,
    recommended_action TEXT NOT NULL
);

CREATE TABLE dim_model (
    model_key       TEXT PRIMARY KEY,
    model_name      TEXT NOT NULL,
    class_weighting TEXT NOT NULL,
    description     TEXT NOT NULL
);

CREATE TABLE fact_batch (
    batch_id             INTEGER PRIMARY KEY,
    product_type_key     INTEGER NOT NULL REFERENCES dim_product_type(product_type_key),
    tier_key             INTEGER NOT NULL REFERENCES dim_quality_category(tier_key),
    quality_score        INTEGER NOT NULL CHECK (quality_score BETWEEN 0 AND 10),
    fixed_acidity REAL, volatile_acidity REAL, citric_acid REAL, residual_sugar REAL,
    chlorides REAL, free_sulfur_dioxide REAL, total_sulfur_dioxide REAL, density REAL,
    ph REAL, sulphates REAL, alcohol REAL,
    is_duplicate         INTEGER NOT NULL CHECK (is_duplicate IN (0, 1)),
    split                TEXT NOT NULL CHECK (split IN ('train', 'test'))
);

CREATE TABLE fact_prediction (
    batch_id           INTEGER NOT NULL REFERENCES fact_batch(batch_id),
    model_key          TEXT    NOT NULL REFERENCES dim_model(model_key),
    actual_tier_key    INTEGER NOT NULL REFERENCES dim_quality_category(tier_key),
    predicted_tier_key INTEGER NOT NULL REFERENCES dim_quality_category(tier_key),
    prob_low           REAL    NOT NULL,
    PRIMARY KEY (batch_id, model_key)
);

CREATE TABLE fact_review_queue (
    batch_id    INTEGER PRIMARY KEY REFERENCES fact_batch(batch_id),
    risk_score  REAL    NOT NULL,                       -- predicted probability of Low Quality
    risk_group  TEXT    NOT NULL REFERENCES dim_risk_group(risk_group),
    queue_rank  INTEGER NOT NULL UNIQUE
);

CREATE TABLE fact_cv_fold (
    model_key TEXT NOT NULL REFERENCES dim_model(model_key),
    fold      INTEGER NOT NULL,
    f1_macro REAL, accuracy REAL, low_recall REAL,
    PRIMARY KEY (model_key, fold)
);

INSERT INTO dim_product_type VALUES (1, 'Red'), (2, 'White');

INSERT INTO dim_quality_category VALUES
    (0, 'Low Quality',      3, 4, 0),
    (1, 'Standard Quality', 5, 6, 1),
    (2, 'High Quality',     7, 9, 1);

INSERT INTO dim_risk_group VALUES
    ('High Risk',   1, 'Top 10% of risk scores (cut-off set on training data)', 'Additional laboratory review'),
    ('Medium Risk', 2, 'Next 20% of risk scores',                               'Supervisor review'),
    ('Low Risk',    3, 'Remaining 70%',                                         'Standard release');

INSERT INTO dim_model VALUES
    ('status_quo',      'Status quo (no model)',        'none',     'Treats every batch as Standard Quality'),
    ('logreg',          'Logistic Regression',          'none',     'Linear boundaries between categories'),
    ('knn',             'KNN (k=5)',                    'none',     'Copies the category of the 5 most similar batches'),
    ('logreg_balanced', 'Balanced Logistic Regression', 'balanced', 'Mistakes on rare categories count more in training; used for risk scores');
