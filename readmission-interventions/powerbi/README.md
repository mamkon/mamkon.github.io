# Power BI Project: Hospital Readmission Interventions

A seven-page Power BI Desktop report, saved as a Power BI Project (PBIP) so every page, visual and DAX measure is readable text.

## Pages

1. Executive Overview
2. Understanding Readmission Risk
3. Patient Prioritisation Strategy
4. Operational Impact Analysis
5. Predictive Model Performance
6. Implementation and Monitoring
7. Canadian Benchmark

## Open it

1. Copy the `data/` folder to `C:\ReadmissionInterventions\powerbi\data\` (or edit the file paths in Power Query to wherever you saved it).
2. Open `Readmission_Interventions.pbip` in Power BI Desktop and select **Refresh**.

## Model

| Table | What it holds |
|---|---|
| `patients` | One row per patient: segments, risk score, test flag, risk tier |
| `risk_tiers` | High, Medium, Low bands and their actions (related to `patients`) |
| `Prior Stays Bands`, `Stay Bands` | Band tables for prior inpatient stays and length of stay (related to `patients` through calculated band columns) |
| `capacity` | Reach of the ranked list vs random calls at 5% to 50% |
| `data_profile` | Mean and median profile, readmitted vs not |
| `cihi_province`, `cihi_trend`, `cihi_breakdown` | Canadian benchmark tables (no relationship to patients, by design) |
| `Capacity %`, `Prevention Rate %` | What-if parameters for the capacity and prevention sliders |
| `_Measures`, `_Scenario Measures` | DAX measures in display folders |

Key DAX measures: Readmission Rate (8.98%), Readmissions Captured (243 at 10%), Random Expected Reach (about 126), Lift vs Random (1.93), Readmissions Prevented (Estimate), Readmission Reduction Opportunity, Break-even Cost Ratio. `DAX_Measures.dax` lists the core measures.

**Model shape:** a star around `patients` (fact) with three dimensions: `risk_tiers`, `Prior Stays Bands` and `Stay Bands`. The CIHI tables are kept separate from patient data on purpose: they describe a different population (all Canadian hospital patients, 2025–2026), so a relationship would imply a comparison the data cannot support. The patient table's `sex` column is shown as "Gender" in the report.
