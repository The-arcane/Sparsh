# Sparsh HapticLang — Human Recognition Study Data

This directory stores **real, voluntary, locally exported trial CSVs** collected using Sparsh's built-in **Measure → Run Study → Export CSV** pipeline.

> **Scientific Integrity Policy:** No synthetic or fabricated participant rows are committed here. All published numbers come strictly from real recorded trials.

## Experimental Conditions Supported in Sparsh v2.2.0
1. `hapticlang_adaptive` — HapticLang v1.0 with Per-Device JND Calibration + Confusion-Aware Contrast Boosts
2. `hapticlang_static` — HapticLang v1.0 default parameters (non-adaptive)
3. `duration_baseline` — Ordinary duration-only buzz baseline (flat amplitude, no structured slot grammar)

## How to Analyze Exported CSVs
```bash
python scripts/analyze_study.py study_data/your_exported_trials.csv
```
Outputs accuracy by condition, hardware tier (`rich` / `amplitude` / `binary`), 95% Wilson CI, confusion matrix, learning curve by trial quartile, median latency (ms), and Shannon bits/min.
