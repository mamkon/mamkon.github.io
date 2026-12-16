"""ETL: load the notebook exports into a SQLite star schema, run every query in
queries.sql, and verify the SQL results against the Python results.

Run from the project folder:  python sql/load_and_verify.py
"""
import sqlite3
from pathlib import Path
import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
DATA, SQL = ROOT / 'data', ROOT / 'sql'
DB = SQL / 'batch_quality.db'

con = sqlite3.connect(DB)
con.executescript((SQL / 'schema.sql').read_text())

# ---- Extract
batches = pd.read_csv(DATA / 'batches.csv')
preds = pd.read_csv(DATA / 'predictions.csv')
queue = pd.read_csv(DATA / 'review_queue.csv')
cv = pd.read_csv(DATA / 'cv_results.csv')

# ---- Transform
fact_batch = pd.DataFrame({
    'batch_id': batches['batch_id'],
    'product_type_key': batches['product_type'].map({'Red': 1, 'White': 2}),
    'tier_key': batches['tier'], 'quality_score': batches['quality'],
    'fixed_acidity': batches['fixed_acidity'], 'volatile_acidity': batches['volatile_acidity'],
    'citric_acid': batches['citric_acid'], 'residual_sugar': batches['residual_sugar'],
    'chlorides': batches['chlorides'], 'free_sulfur_dioxide': batches['free_sulfur_dioxide'],
    'total_sulfur_dioxide': batches['total_sulfur_dioxide'], 'density': batches['density'],
    'ph': batches['pH'], 'sulphates': batches['sulphates'], 'alcohol': batches['alcohol'],
    'is_duplicate': batches['is_duplicate'].astype(int), 'split': batches['split'],
})
fact_prediction = preds.rename(columns={'actual_tier': 'actual_tier_key', 'predicted_tier': 'predicted_tier_key'})
fact_queue = queue[['batch_id', 'risk_score', 'risk_group', 'queue_rank']]
fact_cv = cv[['model_key', 'fold', 'f1_macro', 'accuracy', 'low_recall']]

# ---- Load
fact_batch.to_sql('fact_batch', con, if_exists='append', index=False)
fact_prediction.to_sql('fact_prediction', con, if_exists='append', index=False)
fact_queue.to_sql('fact_review_queue', con, if_exists='append', index=False)
fact_cv.to_sql('fact_cv_fold', con, if_exists='append', index=False)
con.commit()

# ---- Run every named query
out = {}
for block in (SQL / 'queries.sql').read_text().split('-- name: ')[1:]:
    name = block.splitlines()[0].strip()
    out[name] = pd.read_sql_query(block.split('\n', 1)[1], con)
    print(f'\n=== {name}\n{out[name].to_string(index=False)}')

# ---- Verify against Python
py_models = pd.read_csv(DATA / 'model_results.csv').set_index('model')
sq_models = out['model_kpis'].set_index('model_name')
seg_py = queue.groupby('risk_group').agg(n=('batch_id', 'count'), low=('tier', lambda s: (s == 0).sum()))
seg_sq = out['risk_segmentation'].set_index('risk_group')
curve_py = pd.read_csv(DATA / 'capacity_curve.csv').set_index('capacity_pct')
curve_sq = out['capacity_curve'].set_index('capacity_pct')

checks = {f'validation: {c}': bool(out['dq_validation'][c].iloc[0]) for c in out['dq_validation'].columns}
checks['total batches = 6,497'] = int(out['headline_kpis']['total_batches'][0]) == 6497
for m in py_models.index:
    checks[f'{m}: low caught'] = int(sq_models.loc[m, 'low_caught']) == int(py_models.loc[m, 'low_caught'])
    checks[f'{m}: false alarms'] = int(sq_models.loc[m, 'false_alarms']) == int(py_models.loc[m, 'false_alarms'])
    checks[f'{m}: accuracy'] = round(sq_models.loc[m, 'accuracy_pct'], 1) == round(py_models.loc[m, 'accuracy'] * 100, 1)
for g in seg_py.index:
    checks[f'{g}: batches'] = int(seg_sq.loc[g, 'batches']) == int(seg_py.loc[g, 'n'])
    checks[f'{g}: low-quality batches'] = int(seg_sq.loc[g, 'low_quality_batches']) == int(seg_py.loc[g, 'low'])
for c in curve_sq.index:
    checks[f'capacity {c}%: low found'] = int(curve_sq.loc[c, 'low_found']) == int(curve_py.loc[c, 'low_found'])

print('\n=== Verification: SQL vs Python')
for k, v in checks.items():
    print(f"{'PASS' if v else 'FAIL'}  {k}")
assert all(checks.values()), 'SQL and Python disagree'
print(f'\nAll {len(checks)} checks passed. Database: {DB.name}')
