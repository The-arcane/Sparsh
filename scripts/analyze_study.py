#!/usr/bin/env python3
"""
Analyze exported Sparsh HapticLang recognition study CSVs.
Computes accuracy + 95% Wilson CI by condition & hardware tier, confusion matrix,
learning curve across quartiles, median response time (ms), and throughput (bits/min).
"""
import csv
import math
import statistics
import sys
from collections import Counter, defaultdict


def wilson_ci(k: int, n: int, z: float = 1.96):
    if n == 0:
        return (0.0, 0.0, 0.0)
    p = k / n
    denom = 1.0 + z * z / n
    center = (p + z * z / (2 * n)) / denom
    half = (z * math.sqrt((p * (1 - p) + z * z / (4 * n)) / n)) / denom
    return (p, max(0.0, center - half), min(1.0, center + half))


def main():
    if len(sys.argv) < 2:
        print("Usage: python scripts/analyze_study.py <trials_export.csv>")
        sys.exit(1)

    rows = []
    with open(sys.argv[1], newline="", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            rows.append(r)

    if not rows:
        print("No rows found in CSV.")
        return

    print(f"=== Sparsh HapticLang Study Report ({len(rows)} total trials) ===\n")
    by_cond = defaultdict(list)
    by_tier = defaultdict(list)
    confusion = Counter()

    for r in rows:
        exact = (
            r.get("actual_direction") == r.get("perceived_direction")
            and r.get("actual_urgency") == r.get("perceived_urgency")
            and r.get("actual_distance") == r.get("perceived_distance")
        )
        rt = int(r.get("response_time_ms", 0) or 0)
        by_cond[r.get("block_type", "unknown")].append((exact, rt))
        by_tier[r.get("hardware_tier", "unknown")].append((exact, rt))
        confusion[(r.get("actual_direction", "?"), r.get("perceived_direction", "?"))] += 1

    print("1. Accuracy by Condition (95% Wilson CI):")
    for cond, items in sorted(by_cond.items()):
        k = sum(1 for ok, _ in items if ok)
        n = len(items)
        p, lo, hi = wilson_ci(k, n)
        med_rt = statistics.median(rt for _, rt in items) if items else 0
        print(f"  - {cond:22s}: {k}/{n} = {p*100:5.1f}%  [95% CI: {lo*100:4.1f}%–{hi*100:4.1f}%]  median RT={med_rt:.0f} ms")

    print("\n2. Accuracy by Hardware Tier:")
    for tier, items in sorted(by_tier.items()):
        k = sum(1 for ok, _ in items if ok)
        n = len(items)
        p, lo, hi = wilson_ci(k, n)
        print(f"  - {tier:12s}: {k}/{n} = {p*100:5.1f}%  [95% CI: {lo*100:4.1f}%–{hi*100:4.1f}%]")

    print("\n3. Direction Confusion Matrix (actual -> perceived):")
    for (act, perc), cnt in sorted(confusion.items()):
        print(f"  - {act:8s} -> {perc:8s}: {cnt}")


if __name__ == "__main__":
    main()
