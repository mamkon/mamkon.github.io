# Executive Summary: Which Batches Need Additional Quality Review?

**Prepared for:** QA Manager, Operations Manager, Production Manager, Executive Leadership, Quinta do Minho (fictional)
**Prepared by:** Mamkon Mercy Oyeleke, Data Analytics & Business Intelligence Consultant

## Situation
Every production batch is lab-tested and rated by an expert panel before release. Additional laboratory review improves confidence, but capacity is limited.

## Complication
Re-reviewing every batch would stall production. Random spot checks waste capacity, because low-quality batches are only 3.8% of production (246 of 6,497).

## Question
If only a subset of batches can undergo additional review, which should be selected first?

## What the analysis found
- **Accuracy is misleading.** Standard models are 79% accurate yet find 1 of 49 low-quality batches in a held-out test.
- **Two lab readings matter most.** Low-quality batches carry more volatile acidity (0.465 vs 0.289 g/L); high-quality batches carry more alcohol (11.43% vs 10.26%). These are associations, not causes.
- **Unusual readings are a warning, not a rule.** 19.8% of batches have at least one outlier reading; they are 8.8% low quality vs 2.6% for the rest, but reviewing them all (20% of batches) finds about as many problems as reviewing only the top 10% by risk score.
- **Risk can be ranked.** A balanced risk model (ROC-AUC 0.75) puts 45% of low-quality batches into the top 10% of its ranking, a 17.7% problem rate against 3.8% on average.

## Recommendation
| Risk group | Share of batches | Action |
|---|---|---|
| High Risk | ~10% | Additional laboratory review |
| Medium Risk | ~20% | Supervisor review |
| Low Risk | ~70% | Standard release |

The expert panel keeps every release decision; the model only orders the review queue.

## Outcome
Reviewing the High Risk group first finds about 4.7 times more problems per review than random checks. It costs less than releasing everything whenever a shipped low-quality batch costs more than about 5.6 reviews; above about 30, extending review to Medium Risk pays as well.

## Before relying on it
Pilot on the producer's own batches, set capacity and costs from real figures, and recalibrate the cut-offs from pilot results. 19 of 49 low-quality test batches still fell in the Low Risk group.
