# Do It Yourself: Build a Power BI Sales Dashboard (VanArsdel)

A free, self-paced exercise for anyone learning Power BI. You build a three-page sales report from Microsoft's **Dashboard in a Day** sample data (VanArsdel), check every number against a reference, then publish it on GitHub as your first portfolio project.

**You need:** Power BI Desktop (free, Windows) and the Dashboard in a Day files from Microsoft. Allow a few short sittings; one or two stages at a time is enough.

| Resource | What it is |
| --- | --- |
| [Interactive reference guide](https://claude.ai/artifact/2iqvqDK6VnpLuRK3cisv9G) | The finished dashboard, with a build panel for every visual (fields, DAX, formatting), a numbers check and a GitHub publishing guide |
| [Worksheet (PDF, printable)](Power_BI_Worksheet_VanArsdel_Sales_Dashboard.pdf) | Ten stages to fill in as you go, from business questions to your README |
| Worksheet (below) | The same worksheet, to copy into your own notes |

**How it works:** write your answer first, then open "Show the answer" in the guide. If you were wrong, do not erase it. Write what you missed.

Stuck, or want guidance? Email [contact@davaya.ca](mailto:contact@davaya.ca).

*Sample data: Microsoft Dashboard in a Day (VanArsdel), a fictional company. Credit Microsoft in your own README.*

---

Use this beside the [VanArsdel Power BI reference dashboard](https://claude.ai/artifact/2iqvqDK6VnpLuRK3cisv9G). The stage numbers match.

**How it works:** write your answer first, then open “Show the answer” in the guide. If you were wrong, do not erase it. Write what you missed. One or two stages in a sitting is enough.

## Stage 1: Understand the business questions

You work for VanArsdel. Write one question a manager would ask for each page, and what they could decide once they know the answer.

| Page | The manager’s question | What they could decide |
| --- | --- | --- |
| Executive Overview |  |  |
| Product and Market Analysis |  |  |
| Competitive Analysis |  |  |

## Stage 2: Understand the dataset

Open DIAD\_Final\_Report.pbix, save it as VanArsdel\_Report.pbix, and look in Table view.

| Question | My answer |
| --- | --- |
| How many rows are in Sales? |  |
| First and last sale date? |  |
| How many countries? |  |
| How many manufacturers have sales? |  |
| What is one thing this data does not tell us? |  |

## Stage 3: Review table relationships

Open Model view and click each line. Write the columns it joins.

| From | To | Joined on |
| --- | --- | --- |
| Sales | Product |  |
| Product | Manufacturer |  |
| Sales | Geography |  |
| Sales | Date |  |

**Why does Geography join on ZipCountry and not on Zip?**

---

---

**What did I change in the Date table, and why?**

---

---

## Stage 4: Create and validate DAX measures

Build your test table by year. Copy your own results here, then compare with the guide.

| Year | Total Revenue | PY Revenue | YoY Growth % | Matches the guide? |
| --- | --- | --- | --- | --- |
| 2014 |  |  |  |  |
| 2019 |  |  |  |  |
| 2020 |  |  |  |  |
| 2021 |  |  |  |  |

**Why is PY Revenue blank for 2014?**

---

---

**In my own words, what does SAMEPERIODLASTYEAR do?**

---

---

## Stage 5: Build KPI cards

Set the Year slicer to 2021.

| Card | My number | Matches the guide? |
| --- | --- | --- |
| Total Revenue |  |  |
| Previous Year Revenue |  |  |
| YoY Growth % |  |  |
| Total Units Sold |  |  |

**Units and revenue did not grow at the same speed. What does that suggest?**

---

---

## Stage 6: Build charts and matrices

Choose the chart before you open the guide.

| What I want to show | The chart I would use | Why | What the guide used |
| --- | --- | --- | --- |
| Revenue by country |  |  |  |
| Revenue and growth over eight years |  |  |  |
| How the product mix changed |  |  |  |
| Exact numbers for each category and segment |  |  |  |
| Five companies over time |  |  |  |

**One chart that did not match at first, and how I fixed it:**

---

---

## Stage 7: Configure slicers and visual interactions

Use your own report for this test.

| Year | Manufacturer | Segment | Total Revenue | PY Revenue | YoY Growth % |
| --- | --- | --- | --- | --- | --- |
| 2020 | Fabrikam | Moderation |  |  |  |
| 2020 | Wide World Importers | Moderation |  |  |  |

**Which visuals should not change when I pick a different year?**

---

---

**Press Reset filters. What should each slicer show?**

---

---

## Stage 8: Apply conditional formatting

| Where | The rule I set | What the colour means |
| --- | --- | --- |
| YoY Growth % card |  |  |
| Growth comparison chart |  |  |
| Contribution % column |  |  |
| Manufacturer matrix |  |  |

**With Year 2021 and no other filters, which two manufacturers turn red?**

---

## Stage 9: Interpret findings and develop recommendations

### The number that looks wrong

Look at your two growth rates from Stage 7.

| Question | My answer | My evidence |
| --- | --- | --- |
| Is the big one a data error? |  |  |
| Is the growth rate an outlier? |  |  |
| Is the revenue an outlier? |  |  |

Now choose what to do with it. Give every option a fair reason before you decide.

| Option | For | Against |
| --- | --- | --- |
| Report it as it is |  |  |
| Remove the company |  |  |
| Cap the percentage |  |  |
| Keep it, flag it, and show dollars and share |  |  |

**I chose:**

---

**Because:**

---

---

### My three findings

| Page | What happened | How big it is | What I suggest | What I would check first |
| --- | --- | --- | --- | --- |
| 1 |  |  |  |  |
| 2 |  |  |  |  |
| 3 |  |  |  |  |

## Stage 10: Document the completed project on GitHub

- [ ] I built all three pages myself
- [ ] I took screenshots of my own report
- [ ] Every line in \[square brackets\] in the README is now in my own words
- [ ] The credit to Microsoft Dashboard in a Day is still there
- [ ] Someone who had never seen the project read the README and told me what I found

**What they said I found:**

---

---

## Before you publish

Answer these aloud, without notes. Then write one sentence for each.

| Question | My answer |
| --- | --- |
| Why can a growth rate be correct and still not useful? |  |
| Why does only one year get selected at a time? |  |
| Why does Market Share need REMOVEFILTERS? |  |
| Which finding would I show a manager first? |  |

**The part I found hardest, and what helped:**

---

---

---
