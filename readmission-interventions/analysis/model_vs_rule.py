"""Does the predictive model beat a simple hospital rule? (10% capacity, test patients)

Run from this folder:  python model_vs_rule.py
Reads ../powerbi/data/patients.csv (exported by the notebook).
"""
import numpy as np
import pandas as pd

d = pd.read_csv("../powerbi/data/patients.csv")
x = d[d.in_test == 1]
t = pd.DataFrame({
    "patient_id": x.patient_id.values,
    "prior_inpatient": x.prior_inpatient.values,
    "facility": (x.discharge_group == "Transferred to facility").astype(int).values,
    "prior_emergency": x.prior_emergency.values,
    "readmit": x.readmit_30.values, "score": x.risk_score.values})

# Same 10% capacity for every approach: 1,400 calls on the 13,998 test patients
t = t.sort_values("patient_id").reset_index(drop=True)
N, P, K = len(t), int(t.readmit.sum()), round(0.10 * len(t))
base = P / N

def rule_fill(mask):
    """Call everyone the rule flags (a random subset if more than K); fill any spare calls at random."""
    inn, out = t[mask], t[~mask]
    if len(inn) >= K:
        return K * inn.readmit.mean(), len(inn)
    return inn.readmit.sum() + (K - len(inn)) * out.readmit.mean(), len(inn)

def sort_rule(df, keys, k):
    """Top k after sorting by keys (highest first); ties broken at random, so use the expected value."""
    g = (df.groupby(keys).readmit.agg(n="size", pos="sum").sort_index(ascending=False).reset_index())
    left, hit = k, 0.0
    for _, r in g.iterrows():
        take = min(left, r.n); hit += r.pos * take / r.n; left -= take
        if left == 0:
            break
    return hit

RULE_KEYS = ["prior_inpatient", "facility", "prior_emergency"]
rows = [("Random selection", None, K * base)]
for name, mask in [("Rule: 3+ prior stays", t.prior_inpatient >= 3),
                   ("Rule: discharged to a facility", t.facility == 1),
                   ("Rule: 3+ prior stays and facility", (t.prior_inpatient >= 3) & (t.facility == 1))]:
    hit, flagged = rule_fill(mask); rows.append((name, flagged, hit))
rows.append(("Rule: sort by prior stays, facility, ER visits", None, sort_rule(t, RULE_KEYS, K)))
rows.append(("Predictive model (SVM ranking)", None, t.nlargest(K, "score").readmit.sum()))

compare = pd.DataFrame(rows, columns=["Approach", "Flagged by rule", "Readmissions reached"])
compare["Calls"] = K
compare["Recall"] = (compare["Readmissions reached"] / P).round(3)
compare["Precision"] = (compare["Readmissions reached"] / K).round(3)
compare["Lift"] = (compare["Readmissions reached"] / K / base).round(2)
compare["Readmissions reached"] = compare["Readmissions reached"].round(0).astype(int)

# Is the model's edge over the best rule real? Bootstrap the test patients 1,000 times.
rng = np.random.default_rng(42)
key = t.prior_inpatient * 10 + t.facility + np.minimum(t.prior_emergency, 9) * 0.01
gaps = []
for _ in range(1000):
    s = t.assign(key=key).sample(N, replace=True, random_state=int(rng.integers(1e9)))
    m = s.nlargest(K, "score").readmit.sum()
    s = s.assign(tb=rng.random(N)).sort_values(["key", "tb"], ascending=False)
    gaps.append(m - s.head(K).readmit.sum())
gaps = np.array(gaps)
print(f"Model minus best simple rule: {gaps.mean():+.1f} readmissions on average; "
      f"95% interval [{np.percentile(gaps, 2.5):+.0f}, {np.percentile(gaps, 97.5):+.0f}]; "
      f"model ahead in {np.mean(gaps > 0):.0%} of resamples")

sweep = pd.DataFrame([{"Share called": f"{int(f*100)}%", "Model": int(t.nlargest(round(f*N), "score").readmit.sum()),
                       "Best simple rule": round(sort_rule(t, RULE_KEYS, round(f*N))), "Random": round(round(f*N) * base)}
                      for f in [0.05, 0.10, 0.20, 0.30]])
print(sweep.to_string(index=False))
print(compare.to_string(index=False))
