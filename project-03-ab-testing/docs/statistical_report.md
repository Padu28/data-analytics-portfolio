# Statistical report — Project 3

Sources: `sql/01–04`, `notebooks/01_ab_test_analysis.ipynb`, `notebooks/02_simulated_experiment_with_segments.ipynb`.

## 1. Integrity checks (`sql/01`)
| Check | Result | Action |
|---|---|---|
| Rows loaded | 294,478 (2 – 24 Jan 2017) | — |
| Group × page cross-tab | control/new_page **1,928**; treatment/old_page **1,965** | Misaligned users excluded |
| Misaligned rows | **3,893** | Excluded (whole user) |
| Users with more than one row | **3,894** | Excluded (whole user) |
| Users appearing in both groups | **1,895** | Excluded (contaminated) |
| Invalid `converted` / group / NULL keys | 0 / 0 / 0 | — |

### Exclusion waterfall (`sql/02`)
| Stage | Count |
|---|---|
| Raw rows | 294,478 |
| Raw distinct users | 290,584 |
| **Clean users** (exactly one, correctly aligned row) | **286,690** (98.7% of users kept) |

Why drop whole users instead of keeping their first row: a user who saw both pages is contaminated, so neither experience can be credited with their behaviour. The rule was fixed before looking at conversion.

## 2. Sample ratio mismatch
Control **143,293** · Treatment **143,397** (49.98% / 50.02%) · χ² = 0.04 · **p = 0.85** → ✅ no SRM.
Daily treatment share stays between 49.2% and 50.6% across all 23 days (`sql/04`), so there's no sign of an assignment bug.

## 3. Power
Baseline 12.02% · MDE +1.0 pp · α 0.05 · power 0.80 → **17,186 per group required**; we have **143,293** → ✅ well powered.
With this sample, the test could detect effects much smaller than the MDE.

## 4. Primary result
| | Control (old page) | Treatment (new page) |
|---|---|---|
| Users | 143,293 | 143,397 |
| Conversions | 17,220 | 17,025 |
| Conversion rate | **12.02%** | **11.87%** |

- Absolute difference: **−0.14 pp** · relative: **−1.2%**
- **95% CI of the difference: [−0.38, +0.09] pp**
- Two-proportion z-test (two-sided): z = −1.19 · **p = 0.23**
- Cross-check: χ² (2×2, no continuity correction) = 1.4268 = z² ✅ identical p-value

**Interpretation:** the new page did not convert better. The observed difference is slightly negative, and could easily be chance (p = 0.23). More importantly, the whole confidence interval sits **below +0.1 pp**, so the data rule out the +1 pp improvement the redesign needed to be worthwhile.

## 5. Stability over time
Cumulative conversion (`sql/04`, notebook chart): the lines cross only during the first ~10 days, when samples are small. From about 13 Jan, control stays slightly ahead. There's no novelty spike for the new page and no sign of an instrumentation break.

## 6. Simulated extension (⚠️ SIMULATED DATA, seed 2026, 60,000 users)
Purpose: show segment and guardrail analysis, which the Kaggle data can't support. **These numbers are not evidence about any real product.**

| Metric | Lift (pp) | 95% CI | p | Decision impact |
|---|---|---|---|---|
| Conversion (primary) | +0.95 | [+0.50, +1.40] | < 0.001 | Significant; CI includes values below a +1 pp MDE |
| Checkout error (guardrail, limit +0.5 pp) | +0.02 | [−0.20, +0.25] | 0.83 | ✅ Guardrail OK |

| Segment (pre-specified) | Lift (pp) | 95% CI | Significant after Bonferroni (α/3 = 0.0167)? | True simulated lift |
|---|---|---|---|---|
| desktop | +0.75 | [−0.03, +1.53] | No | +0.4 |
| mobile | +1.29 | [+0.71, +1.87] | **Yes** | +1.2 |
| tablet | −0.06 | [−1.60, +1.48] | No | 0.0 |

Every true value lies inside its CI, so the method recovers the truth. Point estimates still vary by noise (e.g. desktop).

## 7. Assumptions & limitations
- Users are independent (randomised at user level); the normal approximation holds (n·p and n·(1−p) ≫ 10).
- The Kaggle dataset doesn't document the product, page differences or business context, so the MDE is an explicit assumption.
- No segments or guardrails exist in the real data, so those analyses are shown on simulated data only.
- Results apply to the population and period tested (Jan 2017).
