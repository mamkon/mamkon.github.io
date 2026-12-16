# Power BI Solution: Which Batches Need Additional Quality Review?

A six-page Power BI Desktop report following the analytics framework **Descriptive → Diagnostic → Predictive → Prescriptive**, saved as a Power BI Project (PBIP) so every table, relationship, measure and visual is readable text. Opened, refreshed and checked in Power BI Desktop.

![Model view: star schema](../images/powerbi/model-view-star-schema.png)

## Open it
1. Copy the `data/` folder in this directory to `C:\BatchQualityReview\powerbi\data\`, or keep it anywhere and change the **DataFolder** parameter (Home → Transform data → Edit parameters). Every table reads its file through that one parameter.
2. Open `Batch_Quality_Review.pbip` in Power BI Desktop and select **Refresh**.
3. To read from SQL Server instead of CSV, replace each table's source with the matching `rpt` view (see `../sql/README.md`).

## Model: a star schema that mirrors the SQL `rpt` layer
| Table | Kind | Grain / content |
|---|---|---|
| `fact_batch` | Fact | One row per production batch (6,497): lab readings, score, keys |
| `fact_review_queue` | Fact | One row per held-out batch (1,300): risk score, risk group key, queue rank |
| `fact_prediction` | Fact | One row per held-out batch per model (5,200): actual and predicted category |
| `fact_cv_fold` | Fact | One row per model per cross-validation fold (40) |
| `dim_product_type`, `dim_quality_category`, `dim_risk_group`, `dim_model` | Dimensions | Labels, business rules, actions, sort orders |
| `dim_predicted_category` | Calculated table | Role-playing copy of the category dimension for the confusion matrix |
| `capacity_curve`, `model_scorecard` | Analysis tables (from SQL views) | Running-total capacity curve; per-model scorecard |
| `correlations`, `feature_importance`, `quality_profile` | Analysis tables (from Python) | Statistics not recomputed in SQL or DAX |
| `Review Capacity %`, `Shipped Defect Cost` | What-if parameters | Assumptions, not data |
| `_Measures` | Measures only | 46 measures in five display folders |

8 single-direction, many-to-one relationships. Why every object is a measure, a calculated column or a table, and why the relationships run the way they do: **[`../docs/DAX_Design_Decisions.md`](../docs/DAX_Design_Decisions.md)**. Full DAX: [`DAX_Measures.dax`](DAX_Measures.dax).

## Pages
| Page | Question | Contents |
|---|---|---|
| 1 Executive Overview | Is quality variation significant enough to justify risk-based review? | 5 KPI cards (6,497 · 5.82 · 246 · 1,277 · 96.2%), score distribution, red vs white, recommendation |
| 2 What Drives Quality? | Which characteristics influence quality outcomes? | Category slicer, 4 reading cards, Spearman correlations, alcohol and volatile acidity by category, low-quality rate by alcohol band |
| 3 Risk Segmentation | Which batches deserve additional attention? | Group sizes (124 · 233 · 943), low-quality rate by group (17.7% vs 3.8%), share of problems found, segmentation matrix |
| 4 Quality Intelligence | What profile characterises high-quality products? | High Quality benchmarks, High vs Low gap in SD units, profile table |
| 5 Predictive Analytics | Can quality risk be identified before release? | Model slicer, Accuracy / Precision / Recall / F1 / ROC-AUC, confusion matrix, defects caught by model, risk weights |
| 6 Decision Support | What should the quality team do? | Capacity and cost sliders, 6 decision KPIs, capacity curve, review queue, decision rules |

![Page 1](../images/powerbi/page-1-executive-overview.png)
![Page 3](../images/powerbi/page-3-risk-segmentation.png)
![Page 6](../images/powerbi/page-6-decision-support.png)

All page screenshots: [`../images/powerbi/`](../images/powerbi/).

## Design
Burgundy theme (`theme_batch_quality.json`): wine `#6C263E` banners and slicer panels, rose `#E58A97` for Standard / Medium, green `#42794F` for High Quality / Low Risk, mauve `#C4A7A9` for comparison series. Every chart has data labels, so colour is never the only cue.

## Sharing
This is a Power BI Desktop project shared on GitHub, not a published Power BI Service report. Number formatting follows the viewer's Windows regional settings.
