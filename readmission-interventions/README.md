# Who to Call First: Predictive Analytics to Support Hospital Readmission Interventions

**Mamkon Mercy Oyeleke** · Data Analytics & Business Intelligence Consultant

A hospital consulting case study. A care-transition team can call only about 10% of discharged patients with diabetes. Which patients should it call first?

**[Read the case study](https://mamkon.github.io/readmission-interventions/)** · **[Interactive dashboard](https://mamkon.github.io/readmission-interventions/dashboard/)** · **[Open the notebook in Google Colab](https://colab.research.google.com/github/mamkon/mamkon.github.io/blob/main/readmission-interventions/notebook/readmission_interventions.ipynb)** · **[Power BI project](powerbi/)**

![Case study overview: from patient records to a follow-up call list](readmission_interventions_pipeline.png)

## Background

Every hospital leader has seen it happen. A patient is discharged, something goes wrong in the weeks that follow, and they return to hospital. For the patient, it means another disruption to recovery. For the healthcare system, it means additional pressure on already limited beds, staff, and resources.

Follow-up calls after discharge can help, but no organisation has unlimited time. When hundreds of patients leave the hospital each month, the challenge is not whether to follow up. The challenge is deciding **who to call first**.

That question became the focus of this project.

Using a public dataset of 69,987 patients with diabetes, I explored how predictive analytics could help identify patients at higher risk of 30-day readmission. The goal was not to replace clinical judgement, but to support better decisions about where limited follow-up resources might have the greatest impact.

In Canada, 9.7% of hospital patients were readmitted within 30 days in 2025–2026, the highest rate since CIHI (Canadian Institute for Health Information) began reporting it in 2015–2016 ([CIHI](https://www.cihi.ca/en/indicators/all-patients-readmitted-to-hospital)). At the same time, diabetes has grown into a major global health concern, with the number of adults living with diabetes rising from about 200 million in 1990 to more than 800 million in 2022 ([WHO, 2024](https://www.who.int/news/item/13-11-2024-urgent-action-needed-as-global-diabetes-cases-increase-four-fold-over-past-decades); [WHO fact sheet](https://www.who.int/news-room/fact-sheets/detail/diabetes)).

**If only 10% of patients can be contacted after discharge, can data help identify the 10% most likely to need support?**

## The decision

Harbourview Community Hospital (fictional) sees about 9 in 100 patients with diabetes return within 30 days. Leadership asked: if the team can make about 1,400 calls for every 14,000 discharges, which 1,400 patients should they call first?

**Recommendation: a two-part pilot.** (A) A shadow test scores every discharge with both a transparent sorting rule and the model, to see which catches more readmissions, without changing care. (B) A randomised test assigns top-10% patients by chance to a nurse call within 48 hours or usual care. Primary outcome: readmission to any hospital within 30 days. Success, fixed in advance: at least 20% fewer readmissions, with about 1,700 patients per group.

## Key results (13,998 patients held back for testing)

| Share called | Calls | Reached: ranked list | Reached: random | Lift |
|---|---|---|---|---|
| 5% | 700 | 139 | 63 | 2.21 |
| **10%** | **1,400** | **243** | **126** | **1.93** |
| 20% | 2,800 | 425 | 251 | 1.69 |
| 30% | 4,199 | 589 | 377 | 1.56 |
| 50% | 6,999 | 857 | 628 | 1.36 |

- Linear support vector machine (SVM), SMOTE inside each training fold, 10-fold cross-validation. Test ROC-AUC 0.635, PR-AUC 0.144.
- Strongest signals: prior inpatient stays (8.1% readmitted with none, 26.5% with three or more) and facility discharge (15.2% vs 6.9% home).
- Race and gender are not model inputs. The top 10% list reaches a similar share of readmissions for women and men (20% and 18%).

## Power BI report

![Executive Overview page](report-pages/page-1.png)

Seven pages: [Executive Overview](report-pages/page-1.png) · [Understanding Readmission Risk](report-pages/page-2.png) · [Patient Prioritisation Strategy](report-pages/page-3.png) · [Operational Impact Analysis](report-pages/page-4.png) · [Predictive Model Performance](report-pages/page-5.png) · [Implementation and Monitoring](report-pages/page-6.png) · [Canadian Benchmark](report-pages/page-7.png).

## Does the model beat a simple hospital rule?

Same 1,400 calls on the same 13,998 test patients:

| Approach | Readmissions reached | Recall | Precision | Lift |
|---|---|---|---|---|
| Random selection | 126 | 10.0% | 9.0% | 1.00 |
| Rule: 3+ prior stays (177 flagged, spare calls at random) | 157 | 12.5% | 11.2% | 1.25 |
| Rule: discharged to a facility | 217 | 17.3% | 15.5% | 1.73 |
| **Simple sorting rule: prior stays, then facility, then emergency visits** | **237** | **18.8%** | **16.9%** | **1.88** |
| Predictive model (SVM ranking) | 243 | 19.3% | 17.4% | 1.93 |

The model is **not materially better** than the simple sorting rule: across 1,000 bootstrap resamples its edge ranged from about 21 fewer to 35 more readmissions, and it came out ahead only 64% of the time. The value comes from prioritising, not from machine learning. Recommendation: start the pilot with the transparent rule and run the model as a challenger. Reproduce with [`analysis/model_vs_rule.py`](analysis/model_vs_rule.py).

## Canadian benchmark and the gender gap

CIHI reports a 9.7% national readmission rate for 2025–2026. In CIHI's data, men are readmitted more often than women (11.5% vs 8.4%); in the diabetes data the gap almost disappears (8.9% vs 9.0%). The two do not conflict: CIHI's rate covers all Canadian hospital patients in 2025–2026 and is a crude rate (not adjusted for age or health), while this analysis covers US patients with diabetes from 1999–2008 and ranks individual risk. Different patients, different years, different measure.

## Repository contents

| Path | What it is |
|---|---|
| `index.html` | Written case study |
| `dashboard/` | Interactive dashboard: call list explorer (model vs rule vs random), risk patterns, break-even calculator, pilot sample-size planner, Canadian benchmark |
| `notebook/readmission_interventions.ipynb` | Full analysis in 12 sections; downloads both public data files and runs end to end |
| `analysis/model_vs_rule.py` | Model vs simple hospital rules at the same 10% capacity, with a bootstrap check |
| `sql/readmission_queries.sql` | 11 SQLite queries: KPIs, segments, medians, window-function call lists, CIHI rankings |
| `powerbi/` | Power BI Project (PBIP): 7-page report, semantic model with DAX measures, theme, and the CSV tables it reads |
| `readmission_interventions_pipeline.png` | Decision-flow diagram |

## How to run

1. Open the notebook in [Google Colab](https://colab.research.google.com/github/mamkon/mamkon.github.io/blob/main/readmission-interventions/notebook/readmission_interventions.ipynb) and choose **Runtime → Run all** (about 3 minutes).
2. The notebook builds `diabetes_readmission.db`, runs the SQL and exports the Power BI tables.
3. To open the report, see [powerbi/README.md](powerbi/README.md).

Tools: Python (pandas, scikit-learn, imbalanced-learn, matplotlib), SQLite, Power BI Desktop (DAX, Power Query), Google Colab.

## Limitations

The score ranks patients; it does not decide care. The data is from US hospitals in 1999–2008, so a Canadian hospital would need to retrain and validate on its own records. Patterns are associations, not causes. The 20% prevention rate used for break-even is an assumption the pilot must measure. Not a clinical tool.

## Data

- Clore, J., Cios, K., DeShazo, J., & Strack, B. (2014). *Diabetes 130-US Hospitals for Years 1999–2008* [Dataset]. UCI Machine Learning Repository. https://doi.org/10.24432/C5230J (CC BY 4.0)
- Canadian Institute for Health Information. (2026). *All Patients Readmitted to Hospital* [Data table]. https://www.cihi.ca/en/indicators/all-patients-readmitted-to-hospital
