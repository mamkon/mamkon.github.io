# Mamkon Mercy Oyeleke · Data Analytics & BI Portfolio

**Live site:** [mamkon.github.io](https://mamkon.github.io) · **LinkedIn:** [mamkon-mercy-oyeleke](https://www.linkedin.com/in/mamkon-mercy-oyeleke/)

I turn public and organizational data into decisions people can defend. Each project below starts with a business question, runs the full pipeline from raw data to a report, and states its sources and limits plainly.

## Case studies

| Project | The question | Tools | Links |
| --- | --- | --- | --- |
| **Who to Call First? Hospital Readmission Interventions** | A care team can call only 10% of discharged patients with diabetes: who should it call first, and does a model beat a simple hospital rule? | Python, scikit-learn, SQL (SQLite), DAX, Power BI | [Case study](https://mamkon.github.io/readmission-interventions/) · [Dashboard](https://mamkon.github.io/readmission-interventions/dashboard/) · [Notebook (Colab)](https://colab.research.google.com/github/mamkon/mamkon.github.io/blob/main/readmission-interventions/notebook/readmission_interventions.ipynb) · [Code and Power BI](readmission-interventions/) |
| **Canadian Breast Cancer Outcomes & Equity Analysis** | Can a team use 7 summary scores instead of 30 measurements and still catch nearly every cancer? Who in Canada waits longest for an answer? | Python, scikit-learn, SQL (SQLite), DAX, Power BI | [Case study](https://mamkon.github.io/breast-cancer-pca/) · [Dashboard](https://mamkon.github.io/breast-cancer-pca/dashboard/) · [Code](breast-cancer-pca/) |
| **Should We Fund It? Breast Biopsy Triage** | Should a donor fund a pilot that reorders biopsy queues so likely cancers are read first? Which model and threshold miss the fewest cancers? | Python, scikit-learn, SQL (SQLite), DAX, Power BI | [Case study](https://mamkon.github.io/biopsy-triage/) · [Dashboard](https://mamkon.github.io/biopsy-triage/dashboard/) · [Code](biopsy-triage/) |
| **Which Batches Need Additional Quality Review?** | If a quality team can re-review only some production batches, which should it check first, and when does review pay off? | Python, scikit-learn, SQL (SQLite), DAX, Power BI | [Case study](https://mamkon.github.io/batch-quality-review/) · [Dashboard](https://mamkon.github.io/batch-quality-review/dashboard/) · [Notebook (Colab)](https://colab.research.google.com/github/mamkon/mamkon.github.io/blob/main/batch-quality-review/python/batch_quality_review.ipynb) · [Code and Power BI kit](batch-quality-review/) |
| **Canada Wildfire Intelligence** | How many large fires does each alert policy miss, and how much review work does it create? | Python, scikit-learn, SQLite, Power BI | [Case study](https://mamkon.github.io/wildfire-triage/) · [Dashboard](https://mamkon.github.io/wildfire-triage/dashboard/) |
| **Ontario Air Quality Decision Research** | How does uncertainty in afternoon ozone across 47 Ontario locations change planning decisions? | Python, Power BI | [Case study](https://mamkon.github.io/air-quality-research/) · [Dashboard](https://mamkon.github.io/air-quality-research/dashboard/) |
| **Ontario Analytics** | How do chronic disease rates and procedure wait times vary across Ontario's Public Health Units and health regions? | Python, Power BI, DAX | [Dashboard](https://mamkon.github.io/ontario-analytics/) · [Data and code](ontario-analytics/) |

## Try it yourself

New to data analytics, or want to practise? Start with **[Who to Call First? Hospital Readmissions](https://mamkon.github.io/readmission-interventions/#try-it-yourself)**. It takes about 45 minutes, runs free in Google Colab and needs nothing installed.

1. [Open the notebook in Google Colab](https://colab.research.google.com/github/mamkon/mamkon.github.io/blob/main/readmission-interventions/notebook/readmission_interventions.ipynb), then choose **Runtime → Run all**.
2. **Checkpoint:** the overall 30-day readmission rate should come out at **8.98%**.
3. Scroll to *Does the Model Beat a Simple Hospital Rule?* **Checkpoint:** with 1,400 calls, the rule reaches **237** readmissions and the model **243**.
4. **Your turn:** change `round(0.10 * len(t))` to `round(0.05 * len(t))` (call only 5% of patients) and run it again. Which wins now, the rule or the model?
5. **Challenge:** write your own rule using other columns, such as age or length of stay. Can you beat 237?

**The lesson to keep:** before you trust a model, test it against the simplest rule a team could use tomorrow.

**New to Power BI?** [Build a sales dashboard yourself](learn/power-bi-vanarsdel/): a ten-stage worksheet ([PDF](learn/power-bi-vanarsdel/Power_BI_Worksheet_VanArsdel_Sales_Dashboard.pdf)) and an [interactive reference guide](https://claude.ai/artifact/2iqvqDK6VnpLuRK3cisv9G) using Microsoft's free Dashboard in a Day (VanArsdel) sample data. It ends with your first project on GitHub.

Stuck, or want guidance applying this to your own data? Email [contact@davaya.ca](mailto:contact@davaya.ca).

## How I work

1. **Start with the decision.** Every report answers a question a stakeholder actually has.
2. **Test honestly.** Models are cross-validated with preparation fitted inside each training fold.
3. **Trace every number.** Figures come from my own code or an official source, cited on the page. Numbers I can't trace don't go in.
4. **Say what the data can't tell you.** Limits, missing provinces and data gaps are stated, not hidden.
5. **Use AI tools openly.** I use Claude, Codex and Google Colab to build faster. The questions, analysis and insights are mine, and I check every figure.

## Repository layout

```text
.
├── index.html, styles.css, script.js   # Portfolio home page
├── breast-cancer-pca/                  # Case study, dashboard, SQL, Python, Power BI project
├── biopsy-triage/                      # Funding case study, dashboard, notebook, SQL, DAX and Power BI guide
├── readmission-interventions/          # Case study, dashboard, notebook, SQL, model-vs-rule check, Power BI project
├── batch-quality-review/               # QA decision-support case study, dashboard, notebook, SQL, Power BI kit, docs
├── wildfire-triage/                    # Case study and dashboard
├── air-quality-research/               # Case study and dashboard
└── ontario-analytics/                  # Dashboard on Public Health Ontario and CIHI data
```

The site is plain HTML, CSS and JavaScript served by GitHub Pages, with no build step. Each project folder has its own README where it needs one.

## Data notices

All case studies in this portfolio use public data from named publishers, used under each publisher’s licence or terms of use, such as Statistics Canada, Public Health Ontario, CIHI and the UCI Machine Learning Repository. No private, patient-level or confidential data is used. The work is for learning and demonstrating analytical method. It is not clinical advice or official statistics, and every source is credited on its page.

Canadian cancer data is adapted from Statistics Canada. This does not constitute an endorsement by Statistics Canada of this product. Other sources are cited on each project page.
