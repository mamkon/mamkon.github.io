# DAX Design Decisions: Measure, Calculated Column or Table?

Every object in the Power BI model was placed deliberately. The rule of thumb used throughout:

| Use a… | When the value… | Stored? | Reacts to slicers? |
|---|---|---|---|
| **Column in the SQL view** (upstream) | is fixed per row and can be computed once in the database | Yes, at refresh | No |
| **DAX calculated column** | is fixed per row, is needed on an axis, slicer or relationship, and is report-specific | Yes, at refresh | No |
| **DAX measure** | depends on what the user has filtered (a total, rate, average or what-if) | No, calculated at query time | Yes |
| **Calculated table** | is a helper structure the source does not provide (role-playing dimension, parameter list) | Yes, at refresh | No |

The principle behind the order: push logic as far upstream as possible (SQL first), so it is computed once, tested once and reused by any tool. DAX is reserved for what only the report needs.

---

## Tables

| Table | Type | Why |
|---|---|---|
| `dim_product_type`, `dim_quality_category`, `dim_risk_group`, `dim_model` | Imported from `rpt` views | Dimensions describe the business (categories, rules, actions). Keeping them as separate tables gives one row per member, clean slicers, and a single place for labels and sort orders. |
| `fact_batch`, `fact_prediction`, `fact_review_queue`, `fact_cv_fold` | Imported from `rpt` views | Facts hold the events at a declared grain (batch; batch × model; held-out batch; model × fold). Measures aggregate them. |
| `capacity_curve`, `model_scorecard` | Imported from `rpt` views | Pre-aggregated results whose logic (running totals, scorecards) is clearer and testable in SQL. |
| `correlations`, `feature_importance`, `quality_profile` | Imported from the Python notebook | Statistics that SQL and DAX should not recompute (Spearman correlation, model weights). |
| `dim_predicted_category` | **Calculated table** (`SELECTCOLUMNS` of `dim_quality_category`) | A *role-playing dimension*. `fact_prediction` has two keys to the same dimension (actual and predicted). Power BI allows only one active relationship between two tables, so the confusion matrix needs a second copy for its columns. Built in DAX so it can never drift from the original. |
| `Review Capacity %`, `Shipped Defect Cost` | **Calculated tables** (`GENERATESERIES`) | What-if parameters. They hold the list of values a slicer offers. They have no relationships, because they are not data; measures read the selected value. |
| `_Measures` | Calculated table holding only measures | Keeps all 46 measures in one place, grouped in display folders, instead of scattered across fact tables. |

## Calculated columns (two, on purpose)

| Column | Why a column and not a measure |
|---|---|
| `fact_batch[Alcohol Band]` | It is used as the **axis** of "Low-Quality Rate by Alcohol Band". Only columns can sit on an axis or in a slicer; a measure returns one number per cell and cannot create categories. The value is fixed for each batch, so storing it costs nothing at query time. |
| `fact_batch[Alcohol Band Order]` | A **sort key** so the bands read low to high ("Below 10%" first) instead of alphabetically. Sort-by-column requires a column. |

Columns computed **upstream in SQL** rather than DAX: `fact_prediction.is_correct` and `fact_review_queue.is_low_quality` (in `rpt` views), and `dim_quality_category.passes_release` and `score_range`. They are row-level facts every tool should agree on, so they live in the database.

**Why not more calculated columns?** Anything that must react to a filter (rates, shares, capacity results) would be wrong as a column, because a column is computed once at refresh and never sees the user's slicer selection.

## Measures (46), and why each group is a measure

| Group | Examples | Why measures |
|---|---|---|
| Core KPIs | `Total Batches`, `Average Quality Score`, `Pass Rate`, `Low Quality Rate` | Totals and ratios must be re-evaluated for whatever product type, category or page filter is active. A ratio stored per row would be summed incorrectly. |
| Drivers | `Average Alcohol`, `High Quality Alcohol` | Averages change with the slicer; the benchmark measures use `CALCULATE` to fix the category to High Quality regardless of the slicer. |
| Risk | `High Risk Batches`, `Group Low Quality Rate`, `Share of All Low Found` | `REMOVEFILTERS ( dim_risk_group )` in the denominator turns a group count into a share of the total: only possible in a measure. |
| Predictive | `Selected Model`, `Accuracy`, `Batches For Selected Model` | They read the model slicer with `SELECTEDVALUE` (defaulting to the balanced model) and look up the scorecard. `model_scorecard` is deliberately *not* related to `dim_model`, so the comparison chart keeps all four models visible while the cards follow the slicer. |
| Decision | `Review Capacity`, `Defects Found Within Capacity`, `Programme Saving` | They depend on the what-if sliders. `Defects Found Within Capacity` stores the capacity in a variable, then counts low-quality batches with `queue_rank <= capacity` using `FILTER ( ALL ( fact_review_queue ), … )`. A column could never see the slider. |

## Relationships (8, all single-direction, many-to-one)

| From (many) | To (one) | Purpose |
|---|---|---|
| `fact_batch[product_type_key]` | `dim_product_type` | Slice batches by Red / White |
| `fact_batch[quality_category_key]` | `dim_quality_category` | Slice batches by category |
| `fact_review_queue[batch_key]` | `fact_batch` | Lets product type and category filters reach the queue through the batch |
| `fact_review_queue[risk_group_key]` | `dim_risk_group` | Risk group labels, actions and sort order |
| `fact_prediction[model_key]` | `dim_model` | The model slicer |
| `fact_prediction[actual_quality_category_key]` | `dim_quality_category` | Confusion matrix rows |
| `fact_prediction[predicted_quality_category_key]` | `dim_predicted_category` | Confusion matrix columns (role-playing copy) |
| `fact_cv_fold[model_key]` | `dim_model` | Cross-validation by model |

`fact_prediction` is not related to `fact_batch`: that would create two filter paths from `dim_quality_category` to the predictions (ambiguity). Single-direction filters keep every path unambiguous.

## Formatting and sort conventions
- Keys and helper columns are hidden, so report authors only see business fields.
- Category, risk group and model names sort by a `sort_order` column, not alphabetically.
- Every measure has a format string and a one-line description (shown as a tooltip in the field list).
