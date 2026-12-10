# Experiment brief: new landing page

> Settings fixed **before** looking at results. The Kaggle dataset has no documented product context, so the product rationale and MDE below are explicit assumptions.

| Item | Value |
|---|---|
| **Product change** | New landing page design (`new_page`) replaces the current page (`old_page`) |
| **Hypothesis** | H₀: conversion(new) = conversion(old). H₁: conversion(new) ≠ conversion(old) (two-sided) |
| **Why we expect a change** | Assumed: a redesigned page with a clearer call to action could lift conversion |
| **Primary metric** | User-level conversion = users with `converted = 1` ÷ users assigned |
| **Guardrail metrics** | None in the Kaggle data → demonstrated with a guardrail (checkout error rate) in the clearly labelled simulated extension |
| **Target population** | All users landing on the page, 2 – 24 Jan 2017 |
| **Randomisation unit** | User (`user_id`) |
| **Allocation** | 50% control / 50% treatment |
| **Significance level (α)** | 0.05, two-sided |
| **Power (1 − β)** | 0.80 |
| **Baseline conversion** | ≈ 12.0% (control rate) |
| **Minimum detectable effect (MDE)** | **+1.0 pp absolute** (≈ +8% relative). Assumed smallest lift worth the redesign and maintenance cost |
| **Required sample size** | **17,186 users per group** (normal approximation) |
| **Actual sample** | 143,293 control / 143,397 treatment → about 8× the required size |
| **Duration** | 22 days (2 – 24 Jan 2017), more than three full weeks |
| **Analysis plan** | Integrity checks → SRM test → two-proportion z-test → 95% CI of the difference → daily trend |
| **Exclusions (pre-specified)** | Users with more than one row, or with group/page misaligned |

## Decision rule (fixed in advance)
| Result | Decision |
|---|---|
| SRM detected (p < 0.001) | Don't decide: investigate assignment |
| Significant positive lift **and** CI lower bound ≥ MDE | **Ship** |
| Significant positive lift, but CI includes values < MDE | Discuss cost vs benefit, or extend the test |
| No significant lift and CI upper bound < MDE | **Don't ship** (any effect is too small to matter) |
| No significant result and CI includes the MDE | **Inconclusive**: run a larger or longer test |
| Significant negative lift | **Don't ship** |
