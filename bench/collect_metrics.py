#!/usr/bin/env python3
"""Sample a running Spring Boot process and its Hikari Actuator metrics.

The collector deliberately uses only Python's standard library.  It writes a
time-series CSV and a JSON summary so benchmark runs retain both raw samples
and a compact validation artifact.
"""

from __future__ import annotations

import argparse
import csv
import json
import math
import os
import platform
import statistics
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path


HIKARI_GAUGES = (
    "hikaricp.connections.active",
    "hikaricp.connections.idle",
    "hikaricp.connections.pending",
    "hikaricp.connections",
    "hikaricp.connections.max",
    "hikaricp.connections.min",
)
HIKARI_TIMERS = (
    "hikaricp.connections.acquire",
    "hikaricp.connections.creation",
    "hikaricp.connections.usage",
    "hikaricp.connections.timeout",
)


def parse_cpu_list(value: str) -> list[int]:
    """Expand Linux taskset-style CPU lists such as ``2-5,8``."""

    result: list[int] = []
    for part in value.split(","):
        part = part.strip()
        if not part:
            continue
        if "-" in part:
            start, end = (int(item) for item in part.split("-", 1))
            if end < start:
                raise ValueError(f"invalid CPU range: {part}")
            result.extend(range(start, end + 1))
        else:
            result.append(int(part))
    if not result:
        raise ValueError("CPU list is empty")
    return result


def read_process(pid: int) -> tuple[int, int, int] | None:
    """Return process CPU ticks, RSS KiB, and thread count."""

    try:
        stat = Path(f"/proc/{pid}/stat").read_text(encoding="ascii")
        fields = stat.rsplit(")", 1)[1].split()
        ticks = int(fields[11]) + int(fields[12])
        rss_line = next(
            line for line in Path(f"/proc/{pid}/status")
            .read_text(encoding="ascii")
            .splitlines()
            if line.startswith("VmRSS:")
        )
        rss_kb = int(rss_line.split()[1])
        threads_line = next(
            line for line in Path(f"/proc/{pid}/status")
            .read_text(encoding="ascii")
            .splitlines()
            if line.startswith("Threads:")
        )
        threads = int(threads_line.split()[1])
        return ticks, rss_kb, threads
    except (FileNotFoundError, StopIteration, ValueError, IndexError):
        return None


def read_frequency(cpu_ids: list[int]) -> float | None:
    values: list[float] = []
    for cpu in cpu_ids:
        path = Path(f"/sys/devices/system/cpu/cpu{cpu}/cpufreq/scaling_cur_freq")
        try:
            values.append(float(path.read_text(encoding="ascii").strip()) / 1000)
        except (FileNotFoundError, PermissionError, ValueError):
            continue
    return statistics.mean(values) if values else None


def read_cpu_ticks(cpu_ids: list[int]) -> dict[int, tuple[int, int]]:
    """Return total and idle ticks for selected logical CPUs."""

    wanted = {f"cpu{cpu}" for cpu in cpu_ids}
    result: dict[int, tuple[int, int]] = {}
    try:
        lines = Path("/proc/stat").read_text(encoding="ascii").splitlines()
    except (FileNotFoundError, PermissionError):
        return result
    for line in lines:
        parts = line.split()
        if not parts or parts[0] not in wanted or len(parts) < 5:
            continue
        try:
            cpu = int(parts[0][3:])
            values = [int(value) for value in parts[1:]]
            total = sum(values)
            idle = values[3] + (values[4] if len(values) > 4 else 0)
            result[cpu] = (total, idle)
        except (ValueError, IndexError):
            continue
    return result


def busy_percent(
    previous: dict[int, tuple[int, int]], current: dict[int, tuple[int, int]]
) -> float | None:
    total_delta = 0
    idle_delta = 0
    for cpu, (total, idle) in current.items():
        if cpu not in previous:
            continue
        old_total, old_idle = previous[cpu]
        total_delta += total - old_total
        idle_delta += idle - old_idle
    if total_delta <= 0:
        return None
    return max(0.0, min(100.0, (1 - idle_delta / total_delta) * 100))


def thermal_counts(cpu_ids: list[int]) -> tuple[int | None, int | None]:
    core_counts: dict[tuple[str, str], int] = {}
    package_counts: dict[str, int] = {}
    for cpu in cpu_ids:
        try:
            core_count = int(Path(
                f"/sys/devices/system/cpu/cpu{cpu}/thermal_throttle/core_throttle_count"
            ).read_text(encoding="ascii").strip())
            package_count = int(Path(
                f"/sys/devices/system/cpu/cpu{cpu}/thermal_throttle/package_throttle_count"
            ).read_text(encoding="ascii").strip())
        except (FileNotFoundError, PermissionError, ValueError):
            continue
        try:
            package = Path(
                f"/sys/devices/system/cpu/cpu{cpu}/topology/physical_package_id"
            ).read_text(encoding="ascii").strip()
        except (FileNotFoundError, PermissionError, ValueError):
            package = str(cpu)
        try:
            core = Path(
                f"/sys/devices/system/cpu/cpu{cpu}/topology/core_id"
            ).read_text(encoding="ascii").strip()
        except (FileNotFoundError, PermissionError, ValueError):
            core = str(cpu)
        core_counts.setdefault((package, core), core_count)
        package_counts.setdefault(package, package_count)
    if not core_counts and not package_counts:
        return None, None
    return sum(core_counts.values()), sum(package_counts.values())


def metric_url(base_url: str, name: str) -> str:
    return f"{base_url.rstrip('/')}/actuator/metrics/{name}"


def read_metric(
    opener: urllib.request.OpenerDirector, base_url: str, name: str
) -> dict[str, float | None]:
    """Read all numeric measurements exposed for one Actuator metric."""

    values: dict[str, float | None] = {
        "VALUE": None,
        "COUNT": None,
        "TOTAL_TIME": None,
        "MAX": None,
    }
    try:
        with opener.open(metric_url(base_url, name), timeout=1) as response:
            payload = json.load(response)
    except (OSError, ValueError, urllib.error.URLError):
        return values
    for measurement in payload.get("measurements", []):
        statistic = measurement.get("statistic")
        if statistic in values:
            try:
                values[statistic] = float(measurement["value"])
            except (KeyError, TypeError, ValueError):
                pass
    return values


def field_name(metric: str, statistic: str) -> str:
    short = metric.removeprefix("hikaricp.").replace(".", "_")
    if metric == "hikaricp.connections":
        short = "connections_total"
    suffix = {
        "VALUE": "value",
        "COUNT": "count",
        "TOTAL_TIME": "total_time",
        "MAX": "max",
    }[statistic]
    return f"{short}_{suffix}"


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pid", type=int, required=True, help="running application PID")
    parser.add_argument(
        "--actuator-url",
        default="http://127.0.0.1:8080",
        help="application base URL (default: %(default)s)",
    )
    parser.add_argument("--duration", type=float, required=True, help="sampling duration in seconds")
    parser.add_argument("--interval", type=float, default=0.25, help="sampling interval in seconds")
    parser.add_argument("--app-cpus", default="2-5", help="CPU list used by the application")
    parser.add_argument("--output", type=Path, required=True, help="time-series CSV output")
    parser.add_argument(
        "--include-timers",
        action="store_true",
        help="also sample Hikari acquire/creation/usage/timeout timers",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    if args.duration <= 0 or args.interval <= 0:
        raise SystemExit("--duration and --interval must be positive")
    cpu_ids = parse_cpu_list(args.app_cpus)
    metrics = list(HIKARI_GAUGES)
    if args.include_timers:
        metrics.extend(HIKARI_TIMERS)
    fields = [
        "elapsed_ms",
        "epoch_ms",
        "process_cpu_pct",
        "rss_kb",
        "process_threads",
        "app_cpus_busy_pct",
        "load1",
        "app_freq_mhz",
        "thermal_core_total",
        "thermal_package_total",
        "thermal_core_delta",
        "thermal_package_delta",
    ]
    for metric in metrics:
        for statistic in ("VALUE", "COUNT", "TOTAL_TIME", "MAX"):
            fields.append(field_name(metric, statistic))

    args.output.parent.mkdir(parents=True, exist_ok=True)
    summary_path = args.output.with_suffix(".summary.json")
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    hz = os.sysconf("SC_CLK_TCK")
    initial_core, initial_package = thermal_counts(cpu_ids)
    started = time.monotonic()
    next_sample = started
    previous_time = started
    # The first row establishes the CPU-time baseline.  Dividing its tick
    # delta by the few microseconds since startup would create a meaningless
    # multi-thousand-percent sample, so CPU percentage starts on row two.
    previous_ticks = None
    previous_cpu_ticks = read_cpu_ticks(cpu_ids)
    rows: list[dict[str, float | int | None]] = []
    actuator_failures = 0

    with args.output.open("w", encoding="ascii", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=fields)
        writer.writeheader()
        while time.monotonic() - started < args.duration:
            now = time.monotonic()
            process = read_process(args.pid)
            if process is None:
                print(f"process {args.pid} exited before sampling completed", file=sys.stderr)
                break
            elapsed = now - started
            row: dict[str, float | int | None] = {
                "elapsed_ms": round(elapsed * 1000),
                "epoch_ms": round(time.time() * 1000),
                "process_cpu_pct": None,
                "rss_kb": process[1],
                "process_threads": process[2],
                "app_cpus_busy_pct": None,
                "load1": os.getloadavg()[0],
                "app_freq_mhz": read_frequency(cpu_ids),
            }
            if previous_ticks is not None and now > previous_time:
                row["process_cpu_pct"] = round(
                    (process[0] - previous_ticks) / hz / (now - previous_time) * 100,
                    2,
                )
            previous_ticks = process[0]
            previous_time = now
            current_cpu_ticks = read_cpu_ticks(cpu_ids)
            selected_busy = busy_percent(previous_cpu_ticks, current_cpu_ticks)
            row["app_cpus_busy_pct"] = (
                round(selected_busy, 2) if selected_busy is not None else None
            )
            previous_cpu_ticks = current_cpu_ticks
            core, package = thermal_counts(cpu_ids)
            row["thermal_core_total"] = core
            row["thermal_package_total"] = package
            row["thermal_core_delta"] = (
                core - initial_core if core is not None and initial_core is not None else None
            )
            row["thermal_package_delta"] = (
                package - initial_package
                if package is not None and initial_package is not None
                else None
            )
            for metric in metrics:
                values = read_metric(opener, args.actuator_url, metric)
                if all(value is None for value in values.values()):
                    actuator_failures += 1
                for statistic, value in values.items():
                    row[field_name(metric, statistic)] = value
            writer.writerow(row)
            stream.flush()
            rows.append(row)
            next_sample += args.interval
            time.sleep(max(0, next_sample - time.monotonic()))

    numeric_summary: dict[str, dict[str, float | int | None]] = {}
    for field in fields:
        if field in {"elapsed_ms", "epoch_ms"}:
            continue
        values = [
            float(row[field]) for row in rows
            if row.get(field) is not None and math.isfinite(float(row[field]))
        ]
        if values:
            numeric_summary[field] = {
                "samples": len(values),
                "mean": round(statistics.mean(values), 4),
                "min": round(min(values), 4),
                "max": round(max(values), 4),
            }
        else:
            numeric_summary[field] = {"samples": 0, "mean": None, "min": None, "max": None}
    summary = {
        "pid": args.pid,
        "actuator_url": args.actuator_url,
        "duration_seconds": args.duration,
        "interval_seconds": args.interval,
        "app_cpus": cpu_ids,
        "samples": len(rows),
        "actuator_metric_failures": actuator_failures,
        "metrics": metrics,
        "python": platform.python_version(),
        "series": numeric_summary,
    }
    summary_path.write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    if not rows:
        raise SystemExit("no samples collected")
    print(json.dumps(summary, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
