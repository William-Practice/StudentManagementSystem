#!/usr/bin/env python3
"""Small dependency-free HTTP benchmark used for local before/after runs."""

import argparse
import json
import os
import platform
import statistics
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor


LOCAL_OPENER = urllib.request.build_opener(urllib.request.ProxyHandler({}))


SCENARIOS = {
    "single": [("GET", "/api/student/2023002", None, 1.0)],
    "list": [("GET", "/api/student", None, 1.0)],
    "mixed": [
        ("GET", "/api/student/2023002", None, 0.8),
        (
            "PUT",
            "/api/student/2023002",
            json.dumps({"name": "学生02", "age": 22, "majorId": "1", "className": "class1"}).encode(),
            0.2,
        ),
    ],
}


def percentile(values, fraction):
    if not values:
        return None
    ordered = sorted(values)
    index = min(len(ordered) - 1, int(round((len(ordered) - 1) * fraction)))
    return ordered[index]


def request(url, method, body):
    headers = {"Accept": "application/json"}
    if body is not None:
        headers["Content-Type"] = "application/json"
    started = time.perf_counter()
    try:
        req = urllib.request.Request(url, data=body, method=method, headers=headers)
        with LOCAL_OPENER.open(req, timeout=10) as response:
            response.read()
            status = response.status
        return time.perf_counter() - started, 200 <= status < 400, status, None
    except urllib.error.HTTPError as error:
        return time.perf_counter() - started, False, error.code, str(error)
    except Exception as error:  # connection and timeout failures are benchmark errors
        return time.perf_counter() - started, False, None, str(error)


def worker(base_url, scenario, deadline):
    definitions = SCENARIOS[scenario]
    schedule = []
    for definition in definitions:
        schedule.extend([definition] * max(1, round(definition[3] * 10)))
    completed = []
    errors = []
    statuses = {}
    position = 0
    while time.perf_counter() < deadline:
        method, path, body, _ = schedule[position % len(schedule)]
        position += 1
        elapsed, ok, status, error = request(base_url.rstrip("/") + path, method, body)
        if ok:
            completed.append(elapsed)
        else:
            errors.append({"latency_ms": round(elapsed * 1000, 3), "status": status, "error": error})
        key = str(status) if status is not None else "transport_error"
        statuses[key] = statuses.get(key, 0) + 1
    return completed, errors, statuses


def process_sample(pid):
    if pid is None:
        return None
    try:
        with open(f"/proc/{pid}/stat", encoding="ascii") as source:
            fields = source.read().rsplit(")", 1)[1].split()
        ticks = int(fields[11]) + int(fields[12])
        with open(f"/proc/{pid}/status", encoding="ascii") as source:
            rss = next(
                int(line.split()[1])
                for line in source
                if line.startswith("VmRSS:")
            )
        return {"ticks": ticks, "rss_kb": rss}
    except (FileNotFoundError, StopIteration, ValueError, IndexError):
        return None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--url", required=True)
    parser.add_argument("--scenario", choices=sorted(SCENARIOS), required=True)
    parser.add_argument("--concurrency", type=int, default=20)
    parser.add_argument("--duration", type=float, default=10)
    parser.add_argument("--output", required=True)
    parser.add_argument("--pid", type=int)
    args = parser.parse_args()

    started = time.perf_counter()
    deadline = started + args.duration
    initial_process = process_sample(args.pid)
    with ThreadPoolExecutor(max_workers=args.concurrency) as pool:
        futures = [pool.submit(worker, args.url, args.scenario, deadline) for _ in range(args.concurrency)]
        samples = []
        while not all(future.done() for future in futures):
            sample = process_sample(args.pid)
            if sample is not None:
                samples.append(sample)
            time.sleep(0.1)
        results = [future.result() for future in futures]
    elapsed = time.perf_counter() - started
    final_process = process_sample(args.pid)

    latencies = [latency for completed, _, _ in results for latency in completed]
    errors = [error for _, worker_errors, _ in results for error in worker_errors]
    statuses = {}
    for _, _, worker_statuses in results:
        for status, count in worker_statuses.items():
            statuses[status] = statuses.get(status, 0) + count
    total = len(latencies) + len(errors)
    report = {
        "url": args.url,
        "scenario": args.scenario,
        "concurrency": args.concurrency,
        "target_duration_seconds": args.duration,
        "elapsed_seconds": round(elapsed, 6),
        "requests": total,
        "successful_requests": len(latencies),
        "errors": len(errors),
        "error_rate": round(len(errors) / total, 6) if total else None,
        "qps": round(total / elapsed, 3) if elapsed else None,
        "latency_ms": {
            "p50": round(percentile(latencies, 0.50) * 1000, 3) if latencies else None,
            "p90": round(percentile(latencies, 0.90) * 1000, 3) if latencies else None,
            "p99": round(percentile(latencies, 0.99) * 1000, 3) if latencies else None,
            "max": round(max(latencies) * 1000, 3) if latencies else None,
            "mean": round(statistics.mean(latencies) * 1000, 3) if latencies else None,
        },
        "status_counts": statuses,
        "environment": {
            "python": platform.python_version(),
            "platform": platform.platform(),
            "pid": os.getpid(),
        },
        "server_process": {
            "pid": args.pid,
            "cpu_percent_of_process": round(
                ((final_process["ticks"] - initial_process["ticks"]) / os.sysconf("SC_CLK_TCK"))
                / elapsed
                * 100,
                3,
            )
            if initial_process and final_process and elapsed
            else None,
            "peak_rss_mb": round(
                max([initial_process["rss_kb"]] + [sample["rss_kb"] for sample in samples] + [final_process["rss_kb"]])
                / 1024,
                3,
            )
            if initial_process and final_process
            else None,
        },
        "error_samples": errors[:10],
    }
    with open(args.output, "w", encoding="utf-8") as output:
        json.dump(report, output, ensure_ascii=False, indent=2)
        output.write("\n")
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
