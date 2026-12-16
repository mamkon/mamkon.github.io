# Data Dictionary

Source: Wine Quality (Cortez et al., 2009), UCI Machine Learning Repository, CC BY 4.0. 6,497 batches (1,599 red, 4,898 white).

## fact_batch (`data/batches.csv`)
| Column | Type | Description |
|---|---|---|
| batch_id | integer | Row identifier added during preparation (1–6,497) |
| fixed_acidity | decimal | Tartaric acid, g/L |
| volatile_acidity | decimal | Acetic acid, g/L; high levels give vinegar-like faults |
| citric_acid | decimal | g/L |
| residual_sugar | decimal | Sugar left after fermentation, g/L |
| chlorides | decimal | Sodium chloride, g/L |
| free_sulfur_dioxide | decimal | Free SO₂ (preservative), mg/L |
| total_sulfur_dioxide | decimal | Free + bound SO₂, mg/L |
| density | decimal | g/cm³ |
| pH | decimal | Acidity scale |
| sulphates | decimal | Potassium sulphate, g/L |
| alcohol | decimal | % by volume |
| quality | integer | Expert rating, 0–10 (observed 3–9) |
| product_type | text | Red or White (added) |
| quality_category | text | Low Quality (3–4), Standard Quality (5–6), High Quality (7–9) (added) |
| tier | integer | 0 Low, 1 Standard, 2 High (added) |
| is_duplicate | boolean | Repeats an earlier identical lab profile and score (added) |
| split | text | train or test (1,300 held-out batches) (added) |

## fact_prediction (`data/predictions.csv`)
One row per held-out batch × model: `batch_id`, `model_key`, `actual_tier`, `predicted_tier`, `prob_low` (predicted probability of Low Quality).

## fact_review_queue (`data/review_queue.csv`)
One row per held-out batch: `risk_score` (balanced model's probability of Low Quality), `risk_group` (High ≥ 0.590, Medium ≥ 0.391, else Low; cut-offs = 90th and 70th percentiles of out-of-fold training scores), `recommended_action`, `queue_rank` (1 = highest risk).

## Supporting files
| File | Contents |
|---|---|
| model_results.csv | Test-set metrics per model, including ROC-AUC for Low Quality |
| cv_results.csv | 10-fold cross-validation scores per model |
| capacity_curve.csv | Low-quality batches found at each review capacity (0–100%) |
| feature_importance.csv | Balanced model weights toward Low Quality (0–1 scaled readings) |
| quality_profile.csv | Mean of each reading by category, and High vs Low gap in SD units |
| correlations.csv | Spearman correlation of each reading with the quality score |
| alcohol_test.csv | Group sizes, means and medians for the alcohol hypothesis test |
| risk_cutoffs.csv | Risk group cut-offs |

## Assumptions (not in the data)
Review capacity and the cost of a shipped low-quality batch are user-set parameters in the dashboard and Power BI, expressed in units of one review.
