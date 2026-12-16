# Power BI Solution: Which Batches Need Additional Quality Review?

A six-page Power BI Desktop report following the analytics framework: **Descriptive → Diagnostic → Predictive → Prescriptive**, saved as a Power BI Project (PBIP) so every page, visual and DAX measure is readable text.
Every value is checked: the SQL layer (`../sql/load_and_verify.py`) matches the Python notebook on 29 of 29 checks.

## Open it
1. Copy the `data/` folder in this directory to `C:\BatchQualityReview\powerbi\data\` (or edit the file paths in Power Query to wherever you saved it).
2. Open `Batch_Quality_Review.pbip` in Power BI Desktop and select **Refresh**.

## Files
| Path | Contents |
|---|---|
| `Batch_Quality_Review.pbip` | Opens the project in Power BI Desktop |
| `Batch_Quality_Review.SemanticModel/` | Model in TMDL: 15 tables (including the measures table), 6 relationships, 45 documented measures in display folders, two what-if tables |
| `Batch_Quality_Review.Report/` | Six pages, 65 visuals, burgundy custom theme |
| `data/` | The CSVs the model imports |
| `DAX_Measures.dax` | The full measure catalogue with an explanation for each |
| `theme_batch_quality.json` | The theme, for reuse in other reports |

## Model
| Table | What it holds | Related to |
|---|---|---|
| `batches` | All 6,497 batches: type, score, category, key lab readings | `quality_categories` |
| `review_queue` | 1,300 held-out batches: risk score, risk group, action, queue rank | `risk_groups`, `quality_categories` |
| `predictions` | Held-out batch × model: actual and predicted category | `models`, `quality_categories`, `predicted_categories` |
| `models` | Test metrics per model (accuracy, precision, recall, F1, ROC-AUC) | slicer for page 5 |
| `model_comparison` | Copy of model results, kept unrelated so the comparison chart always shows all models | none |
| `capacity_curve`, `feature_importance`, `correlations`, `quality_profile` | Results from the Python analysis | none |
| `Review Capacity %`, `Shipped Defect Cost` | What-if parameters (assumptions, not data) | none |

---

## 1. Power Query: data preparation

Load from `data/` in this folder (prepared from `../data`), or from the SQLite tables built by `../sql/load_and_verify.py`.

| Step | Query | Transformation | Why |
|---|---|---|---|
| 1 | `fact_batch` | Load `batches.csv`; set data types (decimal for readings, whole number for `quality`, true/false for `is_duplicate`) | Correct types prevent silent sum/average errors |
| 2 | `fact_batch` | Rename `quality` → `quality_score`; replace spaces in column names with underscores | Consistent naming with the SQL layer |
| 3 | `fact_batch` | Add `product_type_key` (Red = 1, White = 2) and keep `tier` as `tier_key` | Keys for the star schema |
| 4 | `fact_batch` | Validation step: keep a query `dq_checks` that counts rows by type (expect 1,599 and 4,898), nulls (expect 0), pH outside 2.5–4.5 (expect 0) | Visible data quality assessment |
| 5 | `fact_prediction` | Load `predictions.csv`; rename `actual_tier` → `actual_tier_key`, `predicted_tier` → `predicted_tier_key` | Confusion matrix and model KPIs |
| 6 | `fact_review_queue` | Load `review_queue.csv`; keep `batch_id, risk_score, risk_group, queue_rank` | Risk segmentation and queue |
| 7 | `fact_cv_fold` | Load `cv_results.csv` | Cross-validation stability |
| 8 | `dim_model` | Enter the 4 models (see `../sql/schema.sql`); merge `model_results.csv` on `model_key` and keep `roc_auc_low` | ROC-AUC card |
| 9 | Dimensions | Enter `dim_quality_category` (0 Low 3–4, 1 Standard 5–6, 2 High 7–9), `dim_product_type`, `dim_risk_group` (with recommended action); duplicate `dim_quality_category` as `dim_predicted_category` | Labels and actions on every visual |
| 10 | Curves | Load `capacity_curve.csv`, `feature_importance.csv`, `correlations.csv`, `quality_profile.csv` as disconnected tables | Charts that come from the Python analysis |

**Feature engineering already in the data:** quality category, product type, duplicate flag, train/test split, risk score, risk group, queue rank.
**Relationships and what-if parameters:** listed at the top of `DAX_Measures.dax`.

---

## 2. Design

| Element | Colour |
|---|---|
| Sidebar navigation, slicer panels | Wine `#6C263E` |
| Page title banner | `#752B44` with white text |
| Active navigation button | Blush `#EBD0D9`, deep wine text `#4E1A2C` |
| Page background / cards | `#FBF7F8` / white, rounded corners (10), blush border |
| Low Quality / High Risk | Wine `#6C263E` |
| Standard Quality / Medium Risk | Rose `#E58A97` |
| High Quality / Low Risk | Green `#42794F` |
| Other models, benchmarks | Mauve `#C4A7A9` |

Layout: a left sidebar with six page buttons (bookmarks/page navigation), slicers across the top (Product Type, Quality Category, Risk Group, Model), KPI cards beneath, two to three visuals per page. Every chart carries data labels so colour is never the only cue.

---

## 3. Pages

### Page 1 · Executive Overview
**Question:** Is quality variation significant enough to justify risk-based review?
- KPI cards: **Total Batches** 6,497 · **Average Quality Score** 5.82 · **Low Quality Batches** 246 (3.8%) · **High Quality Batches** 1,277 (19.7%) · **Pass Rate** 96.2%
- Column chart: batches by quality score (3–9), coloured by category
- 100% stacked bar: Red vs White quality mix (Red: 3.9% Low, 13.6% High; White: 3.7% Low, 21.6% High)
- Recommendation panel (text): review High Risk batches first; the panel keeps every release decision

### Page 2 · What Drives Quality?
**Question:** Which characteristics influence quality outcomes?
- KPI cards: Average Alcohol · Average Volatile Acidity · Average Sulphates · Average Density (respond to the category slicer)
- Clustered bars by category: Alcohol (10.18 / 10.27 / 11.43), Volatile Acidity (0.465 / 0.346 / 0.289), Sulphates, Density
- Matrix with conditional formatting from `correlations.csv` (strongest: alcohol +0.45, density −0.32, chlorides −0.30, volatile acidity −0.26)
- Insight box: "Associations, not causes. Use as screening signals, not production targets."

### Page 3 · Quality Risk Segmentation
**Question:** Which batches deserve additional attention? (1,300 held-out batches)
- KPI cards: **High Risk** 124 · **Medium Risk** 233 · **Low Risk** 943 · **Risk Rate** 9.5%
- Bar: Group Low Quality Rate by risk group (17.7% / 3.4% / 2.0%) with a reference line at the 3.8% average
- Stacked bar: risk group by product type
- Matrix (segmentation matrix): rows risk group, columns quality category, values batch count

### Page 4 · Quality Intelligence
**Question:** What profile characterises high-quality products?
- KPI cards: High Quality averages (alcohol 11.43%, volatile acidity 0.289, density 0.9930, chlorides 0.045)
- Clustered bar: High vs Low profile for each reading, from `quality_profile.csv`
- Ranked bar: gap in standard-deviation units (volatile acidity −1.07, alcohol +1.05, density −0.64, chlorides −0.50)
- Radar chart (AppSource "Radar Chart" visual): High vs Low profile on 0–1 scaled readings
- Benchmark table: selected batches vs the High Quality benchmark measures

### Page 5 · Predictive Analytics
**Question:** Can quality risk be identified before release?
- Model slicer (default: Balanced Logistic Regression)
- KPI cards: Accuracy · Precision Low · Recall Low · F1 Low · ROC AUC Low

| Model | Accuracy | Precision (Low) | Recall (Low) | F1 (Low) | ROC-AUC (Low) |
|---|---|---|---|---|---|
| Status quo (no model) | 76.5% | n/a | 0.0% | 0.00 | 0.50 |
| Logistic Regression | 78.8% | 100% (1 of 1) | 2.0% | 0.04 | 0.74 |
| KNN (k=5) | 79.5% | 16.7% | 2.0% | 0.04 | 0.70 |
| Balanced Logistic Regression | 50.6% | 9.7% | 59.2% | 0.17 | 0.75 |

- Confusion matrix: rows `dim_quality_category`, columns `dim_predicted_category`
- ROC and precision-recall curves: export images from the notebook (Section 4) or rebuild from `predictions.csv`
- Feature importance bar from `feature_importance.csv` (volatile acidity raises risk most; free sulfur dioxide and alcohol lower it)
- Business translation (text): "Accuracy hides the problem: the standard models are 79% accurate and find 1 of 49 low-quality batches. The balanced model ranks batches well enough to order a review queue."

### Page 6 · Decision Support
**Question:** What should the quality team do?
- Slicers: Review Capacity % (default 10) and Shipped Defect Cost (default 10), both labelled as assumptions
- KPI cards: **Additional Reviews Required** 357 (High + Medium) · **High Risk Batches** 124 · **Capacity Utilisation** · **Potential Risk Reduction** (44.9% of low-quality batches found at 10% capacity) · **Review Efficiency** (16.9 defects per 100 reviews vs 3.8 at random)
- Line chart from `capacity_curve.csv`: % of low-quality batches found vs review capacity, with the random line
- Table: Quality Review Queue (queue rank, batch, product type, risk score, risk group, recommended action), top 25
- Action matrix: High Risk → Additional laboratory review · Medium Risk → Supervisor review · Low Risk → Standard release
- Card: Programme Saving vs Release All at the selected cost ratio

---

## 4. Sharing
This is a Power BI Desktop project shared on GitHub, not a published Power BI Service report. The Radar Chart on page 4 is optional: it needs the AppSource "Radar Chart" visual, so the project ships with a benchmark table and gap chart instead.
