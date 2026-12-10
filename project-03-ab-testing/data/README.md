# data/ — Project 3

1. Download from **https://www.kaggle.com/datasets/zhangluyuan/ab-testing** and put **`ab_data.csv`** here.
   (Inspect its columns first — expected: `user_id, timestamp, group, landing_page, converted`.)
2. Files created by the project:
   - `ab_users_clean.csv`, `ab_daily.csv` ← `sql/05_powerbi_export.sql`
   - `ab_results_summary.csv` ← `notebooks/01_ab_test_analysis.ipynb`
   - `SIMULATED_experiment_data.csv` ← `notebooks/02_simulated_experiment_with_segments.ipynb`

CSVs are git-ignored. The simulated file is fully reproducible from the notebook (seed 2026), so no need to upload it.
