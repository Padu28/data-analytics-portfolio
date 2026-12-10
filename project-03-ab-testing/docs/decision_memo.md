# Decision memo: new landing page test

**To:** Product team · **From:** Padmashree Shah · **Decision:** ❌ **DO NOT SHIP**

---

### Recommendation
We recommend **not shipping** the new landing page. It converted at **11.87%** vs **12.02%** for the current page (**−0.14 pp**, 95% CI −0.38 to +0.09 pp, p = 0.23). That's no improvement, and the data rule out the +1 pp lift the redesign needed to justify its cost.

### Evidence
- **Sample:** 286,690 users over 22 days (2–24 Jan 2017), randomised 50/50. No sample-ratio mismatch (p = 0.85).
- **Data quality:** 3,894 users (1.3%) excluded because they had duplicate or misaligned exposures, including 1,895 who saw both pages.
- **Power:** 143k users per group vs 17k needed for a +1 pp effect, so this is a clear negative result, not a too-small test.
- **Trend:** after the first ~10 days the old page stays slightly ahead. There's no novelty effect.

### Uncertainty & risks
- **Best plausible case:** +0.09 pp, about 1/11 of the minimum worthwhile lift.
- **Worst plausible case:** −0.38 pp, which would cost about 3% of conversions if shipped.
- **Not measured:** revenue per user, bounce rate, page speed and longer-term retention.

### Next steps
1. **Keep the old page.** Archive the new design and its result.
2. **Re-hypothesise from user evidence.** Test a bolder change aimed at the biggest drop-off (in Project 1's store data, view → cart lost 72% of users).
3. **Add guardrails to the next test** (bounce rate, page load time, revenue per user) and pre-register segments such as device.

---
*Analysis: `notebooks/01_ab_test_analysis.ipynb` · Details: `statistical_report.md` · Plan: `experiment_brief.md`*
