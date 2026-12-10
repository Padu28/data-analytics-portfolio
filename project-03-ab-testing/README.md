# Project 3 — A/B Testing & Product Experimentation

> **Tools:** PostgreSQL · Python (Pandas, SciPy, Matplotlib, Seaborn) · Power BI
> **Data:** Kaggle A/B testing dataset — 294,478 rows, 2–24 Jan 2017 · plus a clearly labelled **simulated** extension

![Lift estimate with 95% CI](screenshots/nb_lift_ci.png)

## Business problem
The product team built a **new landing page** and split users randomly between the old page (control) and the new page (treatment).
**Should we ship the new page?** That means it must improve conversion both statistically *and* by enough to matter.

## Decision: ❌ Do not ship
The new page converted at **11.87%** vs **12.02%** for the old page: **−0.14 pp** (95% CI **−0.38 to +0.09 pp**, **p = 0.23**).
The test was large enough (143k users per group vs 17k needed), and the whole CI is far below the **+1 pp** minimum worthwhile lift.
→ [Decision memo](docs/decision_memo.md)

## How the analysis was done
| Step | What I checked | Result |
|---|---|---|
| 1. Pre-registration | Hypothesis, metric, α = 0.05, power 80%, MDE +1 pp, decision rule | [Experiment brief](docs/experiment_brief.md) |
| 2. Integrity | Group/page misalignment, duplicate users, users in both groups | 3,894 contaminated users removed → **286,690 clean users** (98.7% kept) |
| 3. Sample ratio mismatch | Chi-square vs 50/50 design | 49.98% / 50.02%, **p = 0.85**, no SRM |
| 4. Power | Users needed per group for +1 pp | 17,186 needed, 143,293 available |
| 5. Primary test | Two-proportion z-test + 95% CI | z = −1.19, p = 0.23 (cross-checked: χ² = z²) |
| 6. Stability | Daily split and cumulative conversion | Split stays 49.2–50.6% every day; control ahead from ~13 Jan |
| 7. Decision | Apply the pre-registered rule | **Don't ship** |

## Power BI dashboard (3 pages)
Custom "Experiment Lab" theme (control = slate, treatment = indigo). File: [`powerbi/ab_test_dashboard.pbix`](powerbi/ab_test_dashboard.pbix). The model is defined in code in [`powerbi/model_script.tmdl`](powerbi/model_script.tmdl) (TMDL script: tables, Power Query and measures).

**1 · Experiment overview:** users and conversion per variant, lift, p-value, CI, SRM check, decision and experiment brief
![Experiment overview](screenshots/pbi_p1_experiment_overview.png)

**2 · Variant comparison:** cumulative conversion by day, daily assignment split, conversion with 95% CIs, data-quality waterfall
![Variant comparison](screenshots/pbi_p2_variant_comparison.png)

**3 · Segments (⚠️ simulated):** guardrail and device-segment results with Bonferroni correction
![Segments simulated](screenshots/pbi_p3_segments_simulated.png)

Statistical tests are computed in Python and shown in Power BI (`ab_results_summary.csv`, `SIMULATED_segment_results.csv`); Power BI recomputes rates and CIs from user-level data as a cross-check.

## Notebook charts
| Conversion by variant (95% CI) | Cumulative conversion over time |
|---|---|
| ![Conversion](screenshots/nb_conversion_ci.png) | ![Trend](screenshots/nb_cumulative_trend.png) |

## Simulated extension (⚠️ simulated data, not real results)
The Kaggle data has no segments or guardrail metrics, so `notebooks/02_simulated_experiment_with_segments.ipynb` generates a reproducible experiment (seed 2026, 60,000 users) to demonstrate:
- a **guardrail metric** (checkout error rate: +0.02 pp, p = 0.83 → OK)
- **pre-specified device segments** with **Bonferroni correction** (only mobile stays significant)
- a check that the method **recovers the true simulated effects** (every true value lies inside its CI)

![Simulated segment lifts](screenshots/nb_sim_segment_lift.png)

## Repository structure
| Path | Contents |
|---|---|
| `sql/00–05` | Load, integrity checks, clean user-level table, variant results, daily trends, Power BI export |
| `notebooks/01_ab_test_analysis.ipynb` | SRM, power, z-test, CI, charts, decision helper |
| `notebooks/02_simulated_experiment_with_segments.ipynb` | Guardrail, segments, Bonferroni (simulated) |
| `docs/` | Experiment brief, statistical report, decision memo |
| `powerbi/` | `ab_test_dashboard.pbix`, TMDL model script, dashboard spec, DAX measures, custom theme (`experiment_lab_theme.json`) |
| `screenshots/` | Charts and dashboard images |
| `data/` | CSVs (git-ignored; see `data/README.md`) |

## Reproduction steps
1. Download `ab_data.csv` from [Kaggle](https://www.kaggle.com/datasets/zhangluyuan/ab-testing) into `data/`.
2. `createdb abtest`, then from this folder: `psql -d abtest -f sql/00_create_and_load.sql`, then 01 → 05.
3. `pip install -r ../requirements.txt` → run both notebooks.
4. Power BI: open `powerbi/ab_test_dashboard.pbix`. If your folder path differs, open a blank report → TMDL view, paste `powerbi/model_script.tmdl` with your paths, Apply, then Refresh.

## Limitations
- The dataset doesn't document what changed on the page, so the +1 pp MDE is an explicit assumption.
- No revenue, guardrail or segment fields exist in the real data (shown on simulated data only).
- Results apply only to the population and period tested (Jan 2017).
