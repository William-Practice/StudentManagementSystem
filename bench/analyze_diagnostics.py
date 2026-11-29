#!/usr/bin/env python3
"""Compare two diagnostic sweeps produced by ``bench/sweep.sh``."""

from __future__ import annotations

import argparse
import csv
import statistics
from pathlib import Path


def number(row: dict[str, str], key: str) -> float | None:
    try:
        return float(row[key])
    except (KeyError, TypeError, ValueError):
        return None


def values(rows: list[dict[str, str]], key: str) -> list[float]:
    return [value for row in rows if (value := number(row, key)) is not None]


def timer_delta(rows: list[dict[str, str]], prefix: str) -> tuple[float, float]:
    counts = values(rows, f"{prefix}_count")
    totals = values(rows, f"{prefix}_total_time")
    if len(counts) < 2 or len(totals) < 2 or counts[-1] <= counts[0]:
        return 0.0, 0.0
    return counts[-1] - counts[0], totals[-1] - totals[0]


def mean(items: list[float]) -> float | None:
    return statistics.mean(items) if items else None


def maximum(items: list[float]) -> float | None:
    return max(items) if items else None


def aggregate(root: Path, concurrency: int) -> dict[str, float]:
    with (root / "summary.csv").open(encoding="ascii", newline="") as stream:
        wrk = [
            row for row in csv.DictReader(stream)
            if int(row["conc"]) == concurrency
        ]
    if not wrk:
        raise ValueError(f"no concurrency {concurrency} rows in {root / 'summary.csv'}")

    metric_files = sorted(root.glob(f"metrics_c{concurrency}_r*.csv"))
    if len(metric_files) != len(wrk):
        raise ValueError(
            f"{root}: {len(wrk)} wrk rounds but {len(metric_files)} metric files "
            f"for concurrency {concurrency}"
        )
    all_rows: list[dict[str, str]] = []
    host_rows: list[dict[str, str]] = []
    acquire_count = acquire_time = 0.0
    usage_count = usage_time = 0.0
    timeout_count = 0.0
    acquire_max: list[float] = []
    usage_max: list[float] = []
    thermal_core_delta = 0.0
    thermal_package_delta = 0.0

    for path in metric_files:
        with path.open(encoding="ascii", newline="") as stream:
            rows = list(csv.DictReader(stream))
        if not rows:
            raise ValueError(f"empty metric file: {path}")
        all_rows.extend(rows)
        # Old collector versions emitted an invalid process-CPU value on the
        # first row.  elapsed_ms > 0 makes old and corrected files comparable.
        host_rows.extend(row for row in rows if (number(row, "elapsed_ms") or 0) > 0)
        count, total = timer_delta(rows, "connections_acquire")
        acquire_count += count
        acquire_time += total
        count, total = timer_delta(rows, "connections_usage")
        usage_count += count
        usage_time += total
        timeouts = values(rows, "connections_timeout_count")
        if len(timeouts) >= 2:
            timeout_count += max(0.0, timeouts[-1] - timeouts[0])
        acquire_max.extend(values(rows, "connections_acquire_max"))
        usage_max.extend(values(rows, "connections_usage_max"))
        core = values(rows, "thermal_core_delta")
        package = values(rows, "thermal_package_delta")
        thermal_core_delta += max(core, default=0.0)
        thermal_package_delta += max(package, default=0.0)

    pending = values(all_rows, "connections_pending_value")
    result = {
        "concurrency": float(concurrency),
        "rounds": float(len(wrk)),
        "qps": statistics.mean(float(row["qps"]) for row in wrk),
        "p50_ms": statistics.mean(float(row["p50_ms"]) for row in wrk),
        "p99_ms": statistics.mean(float(row["p99_ms"]) for row in wrk),
        "non2xx": sum(float(row["non2xx"]) for row in wrk),
        "active_mean": mean(values(all_rows, "connections_active_value")) or 0.0,
        "active_max": maximum(values(all_rows, "connections_active_value")) or 0.0,
        "pending_mean": mean(pending) or 0.0,
        "pending_max": maximum(pending) or 0.0,
        "pending_nonzero_pct": (
            sum(value > 0 for value in pending) / len(pending) * 100 if pending else 0.0
        ),
        "pool_total_mean": mean(values(all_rows, "connections_total_value")) or 0.0,
        "pool_total_max": maximum(values(all_rows, "connections_total_value")) or 0.0,
        "acquire_avg_ms": acquire_time / acquire_count * 1000 if acquire_count else 0.0,
        "acquire_max_ms": (maximum(acquire_max) or 0.0) * 1000,
        "usage_avg_ms": usage_time / usage_count * 1000 if usage_count else 0.0,
        "usage_max_ms": (maximum(usage_max) or 0.0) * 1000,
        "connection_timeouts": timeout_count,
        "process_cpu_pct": mean(values(host_rows, "process_cpu_pct")) or 0.0,
        "app_cpus_busy_pct": mean(values(host_rows, "app_cpus_busy_pct")) or 0.0,
        "app_freq_mhz": mean(values(host_rows, "app_freq_mhz")) or 0.0,
        "rss_max_kb": maximum(values(host_rows, "rss_kb")) or 0.0,
        "threads_max": maximum(values(host_rows, "process_threads")) or 0.0,
        "thermal_core_delta": thermal_core_delta,
        "thermal_package_delta": thermal_package_delta,
    }
    return result


def percent_change(before: float, after: float) -> float:
    return (after / before - 1) * 100 if before else 0.0


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", type=Path, required=True)
    parser.add_argument("--candidate", type=Path, required=True)
    parser.add_argument("--baseline-label", default="baseline")
    parser.add_argument("--candidate-label", default="candidate")
    parser.add_argument("--concurrency", nargs="+", type=int, default=[16, 32, 64])
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    baseline = {c: aggregate(args.baseline, c) for c in args.concurrency}
    candidate = {c: aggregate(args.candidate, c) for c in args.concurrency}

    print("| Concurrency | Group | QPS | P99 ms | Pending mean/max/nonzero | "
          "Active mean/max | Acquire avg/max ms | Usage avg/max ms | App CPU | CPU busy |")
    print("| ---: | :--- | ---: | ---: | :--- | :--- | :--- | :--- | ---: | ---: |")
    for concurrency in args.concurrency:
        for label, result in (
            (args.baseline_label, baseline[concurrency]),
            (args.candidate_label, candidate[concurrency]),
        ):
            print(
                f"| {concurrency} | {label} | {result['qps']:.0f} | "
                f"{result['p99_ms']:.2f} | {result['pending_mean']:.2f}/"
                f"{result['pending_max']:.0f}/{result['pending_nonzero_pct']:.1f}% | "
                f"{result['active_mean']:.2f}/{result['active_max']:.0f} | "
                f"{result['acquire_avg_ms']:.4f}/{result['acquire_max_ms']:.2f} | "
                f"{result['usage_avg_ms']:.4f}/{result['usage_max_ms']:.2f} | "
                f"{result['process_cpu_pct']:.1f}% | {result['app_cpus_busy_pct']:.1f}% |"
            )
    print("\n| Concurrency | QPS change | P99 change | Pending change | Acquire avg change |")
    print("| ---: | ---: | ---: | ---: | ---: |")
    for concurrency in args.concurrency:
        before = baseline[concurrency]
        after = candidate[concurrency]
        print(
            f"| {concurrency} | {percent_change(before['qps'], after['qps']):+.2f}% | "
            f"{percent_change(before['p99_ms'], after['p99_ms']):+.2f}% | "
            f"{before['pending_mean']:.2f} -> {after['pending_mean']:.2f} | "
            f"{before['acquire_avg_ms']:.4f} -> {after['acquire_avg_ms']:.4f} ms |"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
