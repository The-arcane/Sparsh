# Human Recognition Study Protocol

## Overview
- **Participants:** 4 confirmed anonymised participants (`P01`, `P02`, `P03`, `P04`), consented prior to testing; additional participants optional.
- **Duration:** 15–20 minutes per participant on the primary tested Android device (phone held in hand).
- **Data Isolation:** Each participant ID maintains an isolated calibration profile and SQLite trial log.

## Four-Stage Procedure
1. **Guided Learn (4 min):** Walkthrough of Urgency, Direction, Distance, and Composite lessons with replay.
2. **Block A — Baseline Blind Assessment (4–5 min):** 16 randomised balanced navigation trials using default parameters (`T = 70 ms`), no feedback during trials.
3. **Personal Calibration & Confusion Adaptation (3 min):** Comfortable intensity floor + 2-down-1-up tempo staircase (≤16 trials) + automatic confusion-aware contrast adaptation derived from Block A confusions (≥20% error rate, ≥2 errors).
4. **Block B — Personalised Blind Assessment (4–5 min):** 16 randomised balanced navigation trials using the participant's personalised profile.

## Metrics & Methodological Honesty
- **Reported Metrics:** Exact match accuracy, per-field accuracy (Direction, Urgency, Distance) with **95% Wilson score confidence intervals**, mean response time (ms), N×N confusion matrices, and **Shannon Information Transfer (bits)**.
- **Fixed-Order Limitation:** Because confusion-aware adaptation depends on Block A errors, Block A must precede Block B. Any improvement in Block B may reflect both personalisation and short-term practice/learning effects; this confound is reported transparently.
- **Sample & Population Limitation:** `N = 4` sighted participants represents **preliminary usability testing**, not clinical or population-level validation for blind, low-vision, or deafblind users.
