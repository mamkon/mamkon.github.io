# Who to Call First: Predictive Analytics to Support Hospital Readmission Interventions

**Mamkon Mercy Oyeleke** · Data Analytics & Business Intelligence Consultant

A hospital consulting case study. A care-transition team can call only about 10% of discharged patients with diabetes. Which patients should it call first?

**[Read the case study](https://mamkon.github.io/readmission-interventions/)** · **[Interactive dashboard](https://mamkon.github.io/readmission-interventions/dashboard/)** · **[Open the notebook in Google Colab](https://colab.research.google.com/github/mamkon/mamkon.github.io/blob/main/readmission-interventions/notebook/readmission_interventions.ipynb)** · **[Power BI project](powerbi/)**

![Case study overview: from patient records to a follow-up call list](readmission_interventions_pipeline.png)

## Background

Every day, hospitals discharge patients expecting them to continue recovering at home. Yet some return within weeks, placing further pressure on stretched healthcare resources. Follow-up support may help, but care-transition teams cannot contact every patient after discharge. In Canada, 9.7% of hospital patients were readmitted within 30 days in 2025–2026, the highest rate since CIHI began reporting it in 2015–2016 ([CIHI](https://www.cihi.ca/en/indicators/all-patients-readmitted-to-hospital)).

> **If only a small proportion of patients can receive follow-up support, which patients should be prioritised first?**

**Business scenario:** Harbourview Community Hospital (fictional) wants to improve post-discharge follow-up for patients with diabetes. Its team can contact only about 10% of discharged patients.

**Business problem:** the challenge is not simply predicting readmission; it is allocating a limited number of calls for the greatest impact, while clinical teams remain responsible for all care decisions.

**Success criteria:** identify higher-risk groups; reach more future readmissions than random selection with the same calls; show whether a model is needed or a simpler rule does as well; give leadership actionable insights; and lay the foundation for a properly designed pilot.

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

## Try it yourself

Want to work through this analysis yourself? It takes about 45 minutes, runs free in Google Colab and needs nothing installed.

1. [Open the notebook in Google Colab](https://colab.research.google.com/github/mamkon/mamkon.github.io/blob/main/readmission-interventions/notebook/readmission_interventions.ipynb), then choose **Runtime → Run all**.
2. **Checkpoint:** the overall 30-day readmission rate should come out at **8.98%**.
3. Scroll to *Does the Model Beat a Simple Hospital Rule?* **Checkpoint:** with 1,400 calls, the rule reaches **237** readmissions and the model **243**.
4. **Your turn:** change `round(0.10 * len(t))` to `round(0.05 * len(t))` (call only 5% of patients) and run it again. Which wins now, the rule or the model?
5. **Challenge:** write your own rule using other columns, such as age or length of stay. Can you beat 237?

**The lesson to keep:** before you trust a model, test it against the simplest rule a team could use tomorrow.

Stuck, or want guidance applying this to your own data? Email [contact@davaya.ca](mailto:contact@davaya.ca).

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
