# Which Batches Need Additional Quality Review?
### Using Analytics to Support Quality Assurance Decisions

**Case study:** https://mamkon.github.io/batch-quality-review/ · **Interactive dashboard:** https://mamkon.github.io/batch-quality-review/dashboard/

![Project workflow](images/batch_quality_workflow.png)

> Illustrative scenario: Quinta do Minho is a fictional beverage producer. Data: Wine Quality (Cortez et al., 2009), UCI Machine Learning Repository, CC BY 4.0. Wine is the demonstration dataset; the method applies to food, beverage, pharmaceutical, consumer goods and manufacturing quality teams.

## Executive summary
Low-quality batches are rare (3.8% of 6,497) and standard models that look 79% accurate find almost none of them. A risk score built from routine lab readings concentrates them: the 10% of held-out batches it ranks highest contain **45% of all low-quality batches** (a 17.7% low-quality rate against 3.8% on average). Reviewing that group first finds about **4.7 times more problems per review** than random checks, and beats releasing everything once a shipped low-quality batch costs more than about **5.6 reviews**. Recommendation: a three-tier, risk-based review programme in which the expert panel keeps every release decision.

## Business problem
The management of Quinta do Minho is facing a capacity problem in quality assurance. As a Data Analyst working with the Quality Assurance team, I was tasked with presenting to stakeholders an answer to one question: **if only a subset of production batches can undergo additional review, which should be selected first?**

| Stakeholder | Concern |
|---|---|
| QA Manager | Defective product reaching customers |
| Operations Manager | Keeping production moving |
| Production Manager | Unnecessary testing |
| Executive Leadership | Balancing quality, cost and risk |

## Methodology (analytics maturity framework)
| Stage | Question | Method |
|---|---|---|
| Descriptive | What does quality look like today? | Distribution, pass rate, red vs white |
| Diagnostic | What separates high- and low-quality batches? | Spearman correlations, category profiles, Welch's t-test (means), Mann–Whitney U (distributions) |
| Predictive | Can risk be identified before release? | Logistic Regression, KNN, Balanced Logistic Regression vs status quo; 10-fold stratified CV; ROC-AUC, precision-recall; one test on 1,300 held-out batches |
| Prescriptive | What should the quality team do? | Risk groups from out-of-fold cut-offs, review queue, capacity curve, cost break-even |

## Key insights
| Finding | Evidence |
|---|---|
| Problems are rare | 246 Low Quality batches (3.8%); pass rate 96.2%; average score 5.82 |
| Two readings stand out | Volatile acidity 0.465 (Low) vs 0.289 (High); alcohol 11.43% (High, n = 1,277) vs 10.26% (others, n = 5,220) |
| Outliers signal risk | 19.8% of batches have an unusual reading (1.5 × IQR, within type): 8.8% low quality vs 2.6%; volatile-acidity outliers 24.4% |
| Accuracy hides the problem | Standard models 78.8–79.5% accurate, 1 of 49 low-quality batches found |
| Risk ranking works | Balanced model: 29 of 49 found, ROC-AUC 0.75 |
| Risk concentrates | High Risk 9.5% of batches, 44.9% of low quality; High + Medium 27% of batches, 61% of low quality |

## Recommendations
1. Adopt risk-based review; the model orders the queue, the panel decides release.
2. High Risk → additional laboratory review; Medium Risk → supervisor review; Low Risk → standard release.
3. Set review depth from the producer's own costs and capacity (dashboard sliders).
4. Pilot and validate on the producer's own batches.
5. Monitor volatile acidity and alcohol as early-warning signals (associations, not causes).

## Repository structure
```
batch-quality-review/
├── index.html                  Case study page
├── dashboard/                  Six-page browser dashboard (Chart.js)
├── python/                     batch_quality_review.ipynb (runs in Google Colab, loads data from UCI)
├── sql/                        T-SQL: 01 schemas & tables · 02 staging load · 03 ETL procedure · 04 reporting views · 05 analysis queries · tests/
├── powerbi/                    Batch_Quality_Review.pbip (star schema, 46 measures, 6 pages) · DAX_Measures.dax · theme · data/
├── data/                       Notebook exports used by SQL and Power BI
├── docs/                       executive_summary.md · data_dictionary.md
└── images/                     Workflow diagram, social preview
```

## Reproduce
1. Run `python/batch_quality_review.ipynb` (Colab or local: pandas, scikit-learn, scipy, seaborn). It writes `data/`.
2. Run `sql/01`→`05` on SQL Server or Azure SQL (see `sql/README.md`). `python sql/tests/test_tsql_logic.py` checks the SQL logic against the Python results (18 of 18 pass).
3. Open `powerbi/Batch_Quality_Review.pbip` in Power BI Desktop (see `powerbi/README.md`). Design choices: `docs/DAX_Design_Decisions.md`.

![Power BI Executive Overview](images/powerbi/page-1-executive-overview.png)

## Limitations
- 49 low-quality batches in the test set; each moves recall by about 2 points.
- The target is expert judgement; 19 low-quality batches still fall in the Low Risk group.
- Regional data, not one producer's; no costs, capacity or dates (costs and capacity are labelled assumptions).
- About 18% of rows repeat a lab profile; flagged, and the conclusions hold without them.

## Future enhancements
Statistical process control charts once production dates are available; separate red and white models; recalibrate cut-offs from pilot results.

**Learning foundation:** Toronto Metropolitan University, The Chang School, Data Analytics: Advanced Methods (Dr. Ceni Babaoglu; TA Sazia Afreen).
**Author:** Mamkon Mercy Oyeleke, Data Analytics & Business Intelligence Consultant.
