# Local HTTP Baseline

This is a local before/after measurement for the structural database change. It is not a production capacity claim.

## Protocol

- Host: Ubuntu 24.04, kernel 6.17.0-35-generic, Java 17.0.17, MySQL 8.0.46.
- Server: Spring Boot 3.2.5, one JVM per run, loopback HTTP.
- Load: 20 Python threads, 10 seconds per scenario, no proxy, warmed JVM.
- Old: detached worktree at commit `6ad75329a979450c11fb3606a44bbf82ad7089ee`, restored pre-change database dump.
- Current: working tree, `wry_clean.sql` structural schema, isolated database with the same 41/52/15/1 data counts.
- Scenarios: `single` GET `/api/student/2023002`; `list` GET `/api/student`; `mixed` 80% detail GET and 20% student PUT.
- Runner: [http_bench.py](http_bench.py). Each JSON file is the raw stdout-equivalent result for one run.
- Scope: these numbers come from a Python threaded client against the `/api/student` endpoints. The `wrk` sweeps below use a different client, a different endpoint (`/api/major/1/courses`), and a different CPU-affinity and warm-up protocol, so QPS must not be compared across sections.

## Results

| Scenario | Version | QPS | P50 ms | P90 ms | P99 ms | Error rate | CPU % | Peak RSS MB |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Single query | old | 4,597.188 | 4.149 | 6.365 | 8.662 | 0% | 222.074 | 255.016 |
| Single query | current | 4,510.413 | 4.210 | 6.388 | 8.704 | 0% | 228.874 | 242.531 |
| List page | old | 4,575.142 | 4.141 | 6.320 | 8.660 | 0% | 225.236 | 255.055 |
| List page | current | 4,491.552 | 4.234 | 6.355 | 8.552 | 0% | 236.700 | 243.102 |
| Mixed read/write | old | 4,479.819 | 4.223 | 6.516 | 8.835 | 0% | 239.665 | 255.457 |
| Mixed read/write | current | 4,366.972 | 4.352 | 6.622 | 8.919 | 0% | 248.455 | 243.461 |

## Interpretation

On this small local dataset and this run, the current version is slightly slower in QPS than the old version: about 1.9% for single query, 1.8% for list, and 2.5% for mixed read/write. P99 is effectively unchanged within this single-run measurement. The lower RSS is not enough evidence to call a memory improvement.

The change was made for data correctness and constraints, not as a performance optimization. These numbers must not be used as a claim of improved throughput. Repeated runs, larger data, and a controlled connection-pool protocol are still needed before drawing a performance conclusion.

## Instrumented Concurrency Sweep (2026-11-28)

This run measures the current version only. It locates a local saturation point and checks two possible confounders; it is not a production capacity claim.

### Protocol

- Endpoint: `GET /api/major/1/courses` over loopback HTTP.
- Load generator: `wrk`, 2 threads, concurrency 1/2/4/8/16/32/64, 10 seconds per level, 3 rounds per level.
- CPU isolation: application on logical CPUs 2-5; `wrk` on logical CPUs 0-1.
- JVM: `-Xms512m -Xmx512m -XX:+AlwaysPreTouch`; Spring `bench` profile; Hikari minimum/maximum pool size 20/20.
- Warm-up: 3 seconds at concurrency 16, followed by a 2-second pause. This is the protocol as run on this date; runs from 2026-11-29 use 8 seconds, and the first-round shortfall described below persists at either length.
- Frequency: mean `scaling_cur_freq` of application CPUs 2-5, sampled once per second.
- Pool use: `hikaricp.connections.active`, sampled at 10 Hz during all three concurrency-64 rounds. Hikari total and maximum were also read after warm-up.
- Runner: [sweep.sh](sweep.sh). Raw outputs are under [`raw-20261128-instrumented/`](raw-20261128-instrumented/).

### Results

| Concurrency | Mean QPS | Mean P50 ms | Mean P99 ms | Non-2xx/3xx |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 4,386 | 0.20 | 0.55 | 0 |
| 2 | 10,348 | 0.18 | 0.37 | 0 |
| 4 | 18,323 | 0.20 | 0.46 | 0 |
| 8 | 23,052 | 0.33 | 0.81 | 0 |
| 16 | 26,146 | 0.58 | 1.54 | 0 |
| 32 | 25,836 | 0.98 | 10.55 | 0 |
| 64 | 24,376 | 2.28 | 23.04 | 0 |

Throughput peaks around concurrency 16 in this run. At concurrency 32 and 64, throughput no longer increases while P99 rises sharply.

### Confounder Checks

**CPU frequency and thermal throttling.** Across three rounds, the application CPU frequency averaged 3.62 GHz at concurrency 1 and 3.68 GHz at concurrency 64. The later level did not show the proposed greater-than-10% frequency drop. However, kernel thermal-throttle counters increased during the complete sweep. Because the counters were captured at sweep start and end rather than per level, this run does not establish which level triggered them. The concurrency-64 result therefore remains a local observation, not a hard capacity limit.

**Connection-pool use.** After warm-up, Hikari reported `active=0`, `total=20`, and `max=20`; total connections must not be interpreted as active use. The three concurrency-64 rounds produced 300 active-connection samples: mean 11.75, range 4-20, with 22 samples (7.33%) at the pool limit. The pool was not continuously saturated, but database or pool pressure could not be ruled out at the time of this run. These samples do not identify the limiting component on their own, and the gauge has since proved unsuitable for quantitative use (see the active-connection caveat in the last section). The server-side measurement of 2026-11-29 later ruled database pressure out.

The defensible conclusion is limited to the measured knee: under this protocol, concurrency 16 had the highest mean throughput, and additional concurrency increased tail latency without increasing throughput. Isolating the limiting component required at least Hikari pending-connection samples and database query-time measurements; both were collected on 2026-11-29 and are reported in the last section.

## Hikari Pool-Size A/B Follow-up (2026-11-28)

This follow-up changes only the bench-profile Hikari maximum from 20 to 40; the minimum remains 20. The runner, endpoint, CPU affinity, JVM flags, concurrency order, duration, and three-round protocol are the same as the instrumented sweep above. The formal pool-40 raw outputs are under [`raw-20261128-pool40-full/`](raw-20261128-pool40-full/).

An earlier pool-40 pilot started directly at concurrency 16. Its first round was not comparable with the pool-20 run because it omitted the preceding 1/2/4/8 levels that had provided additional JIT warm-up. That pilot is retained under [`raw-20261128-pool40/`](raw-20261128-pool40/) but excluded from this table.

| Concurrency | Pool 20 QPS | Pool 40 QPS | QPS delta | Pool 20 P99 ms | Pool 40 P99 ms | P99 delta |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 16 | 26,146 | 25,472 | -2.58% | 1.54 | 1.78 | +16.05% |
| 32 | 25,836 | 25,852 | +0.06% | 10.55 | 3.18 | -69.85% |
| 64 | 24,376 | 24,646 | +1.10% | 23.04 | 21.80 | -5.35% |

All pool-40 requests returned 2xx/3xx responses. At concurrency 64, 300 Hikari active-connection samples had a mean of 27.34 and a range of 1-38; none reached the configured maximum of 40. Increasing the pool limit coincided with a large P99 reduction at concurrency 32, while throughput remained effectively unchanged. At concurrency 64, however, the P99 reduction was small and the pool never reached 40, so the old 20-connection limit was not the sole cause of the remaining tail latency. Thermal-throttle counters also increased during this run, so these local A/B results should not be generalized beyond the recorded protocol.

## Detailed metric collection

For a future sweep, set `COLLECT_METRICS=1` when invoking [`sweep.sh`](sweep.sh). Each round then writes `metrics_c<concurrency>_r<round>.csv` and its `.summary.json` beside the wrk output. [`collect_metrics.py`](collect_metrics.py) samples process CPU/RSS/thread count, selected-CPU busy percentage, load average, application CPU frequency, cumulative core/package thermal-throttle counters, and Hikari active/idle/pending/total/max/min gauges. `METRIC_TIMERS=1` additionally records Hikari acquire/creation/usage/timeout timer measurements. The default interval is 250 ms and can be changed with `METRIC_INTERVAL`; the collector disables proxy use for localhost Actuator requests.

## Pool 20 vs 40 diagnostic rerun (2026-11-29)

Both groups used the full 1/2/4/8/16/32/64 sequence, three 10-second rounds per level, the same CPU affinity and JVM flags, and 250 ms detailed metric sampling. The only configuration difference was Hikari `maximum-pool-size`; `minimum-idle` remained 20. Each group contains 21 successful wrk rounds and 840 metric samples, with no non-2xx/3xx responses and no Actuator collection failures. Raw evidence and exact hashes are under [`raw-20261129-pool20-diagnostic/`](raw-20261129-pool20-diagnostic/) and [`raw-20261129-pool40-diagnostic/`](raw-20261129-pool40-diagnostic/). [`analyze_diagnostics.py`](analyze_diagnostics.py) reproduces the aggregation below.

| Concurrency | Pool | Mean QPS | Mean P99 ms | Pending mean / max / nonzero | Active mean / max | Acquire mean / max ms | Usage mean / max ms | App CPU | Bound CPUs busy |
| ---: | :--- | ---: | ---: | :--- | :--- | :--- | :--- | ---: | ---: |
| 16 | 20 | 25,139 | 1.66 | 0.00 / 0 / 0.0% | 9.33 / 13 | 0.0003 / 2.70 | 0.0074 / 6.00 | 388.5% | 98.0% |
| 16 | 40 | 25,093 | 1.80 | 0.00 / 0 / 0.0% | 7.99 / 13 | 0.0003 / 3.69 | 0.0086 / 10.00 | 389.5% | 98.0% |
| 32 | 20 | 24,729 | 11.05 | 0.00 / 0 / 0.0% | 12.56 / 19 | 0.0064 / 11.20 | 0.1150 / 21.00 | 397.0% | 99.6% |
| 32 | 40 | 25,615 | 3.18 | 0.00 / 0 / 0.0% | 16.67 / 22 | 0.0003 / 4.02 | 0.1214 / 13.00 | 397.1% | 99.4% |
| 64 | 20 | 23,720 | 22.54 | 0.79 / 9 / 46.7% | 10.58 / 20 | 0.0654 / 32.28 | 0.1245 / 24.00 | 398.4% | 99.7% |
| 64 | 40 | 25,165 | 20.98 | 0.00 / 0 / 0.0% | 26.37 / 38 | 0.0032 / 7.94 | 0.5744 / 36.00 | 398.2% | 99.6% |

At concurrency 16, changing the pool limit had no useful effect: QPS changed by -0.18% and P99 increased by 0.14 ms. At concurrency 32, pool 40 raised QPS by 3.58% and reduced P99 by 71.21%. The 250 ms pending gauge did not catch the short pool-20 queue, but the Hikari acquire timer recorded an 11.20 ms maximum; with pool 40, the acquire mean fell from 0.0064 ms to 0.0003 ms and the maximum fell to 4.02 ms.

At concurrency 64, pool 40 raised QPS by 6.09% but reduced P99 by only 6.95%. It removed observable connection waiting: pending fell from a 0.79 mean, 9 maximum, and 46.7% nonzero samples to zero, while the acquire maximum fell from 32.28 ms to 7.94 ms. However, Hikari usage time, which measures how long a connection is held rather than pure SQL execution time, increased from a 0.1245 ms mean to 0.5744 ms as active connections increased from a 10.58 mean to 26.37. The application still consumed about 398% CPU and the four bound logical CPUs remained about 99.6% busy. The evidence therefore supports two simultaneous effects: pool 20 caused connection-wait spikes, while at pool 40 and concurrency 64 the remaining tail latency is dominated elsewhere, with CPU saturation and increased connection-held time both present. Exact SQL execution time is now measured directly and stays at about 0.094 ms in both pools (see the last section).

## Server-side SQL time in the same windows (2026-11-29)

The diagnostic rerun above left one question open: whether the increase in Hikari `usage` time at concurrency 64 reflects a slower database or threads that hold connections while descheduled. [`digest-snap.sh`](digest-snap.sh) and [`digest-diff.sh`](digest-diff.sh) close it by diffing `performance_schema.events_statements_summary_by_digest` around every wrk round, so SQL execution time and connection-held time are read from the same window.

- Target statement: the one behind `GET /api/major/1/courses` (`SELECT courseId, majorId, ...`, digest `d1019e7f...`). Statement counts match request counts within 1%, so one request maps to one statement.
- `db_avg = ΔSUM_TIMER_WAIT / ΔCOUNT_STAR`, in milliseconds. Snapshots are paired by tag, `*-before-*` against `*-after-*`. `SUM_CPU_TIME` is always 0 on this MySQL build and is not used; `lock` and `rows_ex` are reported as stability checks.
- Timer columns require `METRIC_TIMERS=1`. The default leaves only the six gauges, which cannot express a mean hold time.

Across 26 windows (concurrency 32 and 64, pool 20 and 40, with and without timer sampling): `db_avg` 0.088–0.103 ms with a mean of about 0.095, `lock` 0.6–0.7 µs, and `rows_ex` 22 in every window. The distribution is flat, with no trend against concurrency or pool size.

| Pool | QPS | usage mean | acquire mean | db_avg | gap = usage − db_avg | gap share |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 40 | 23,027 | 0.627 | 0.0059 | 0.0940 | 0.533 | 85% |
| 40 | 24,689 | 0.586 | 0.0041 | 0.0940 | 0.492 | 84% |
| 20 | 23,589 | 0.129 | 0.0629 | 0.0941 | 0.035 | 27% |
| 20 | 23,356 | 0.131 | 0.0569 | 0.0967 | 0.034 | 26% |

All values in milliseconds, concurrency 64, warm rounds only; the first round of each group is discarded.

Two readings follow. First, the `usage` means bracket the earlier diagnostic figures (0.1245 and 0.5744 ms) to within 3%, so the 4.6× increase is reproduced by a second independent batch rather than resting on one measurement. Second, the increase is not SQL: `db_avg` stays flat at 0.094 ms in both pools, while the non-SQL share of connection-held time rises from 26% to 85% and the absolute gap grows about 15×, from 0.035 ms to 0.53 ms.

Reframing the concurrency-64 result: a larger pool does not make the database faster. It lengthens the interval during which a thread holds a connection but is not executing a statement, and it removes observable connection waiting, with `acquire` falling from roughly 60 µs to 5 µs. On this CPU-bound host the two effects cancel: QPS stays in the 23–25k band and P99 stays at 20–23 ms in both pools. Database access accounts for about 3.5% of the roughly 2.7 ms request latency at concurrency 64; the remainder is application-side work, which this instrumentation bounds but does not further decompose.

One caveat affects the earlier active-connection figures. Sampled `hikari_active` values run two to three times higher than a hold-based estimate (`usage × QPS`) of average in-flight connections, so the gauge is not a quantitative source. Its recorded means of 10.58 and 26.37 remain usable as trend indicators only; the conclusion that the pool-40 case never reached its cap still holds.

Reproduction:

    COLLECT_METRICS=1 METRIC_TIMERS=1 LEVELS=64 ROUNDS=3 DUR=10 TAG_POOL=p40timer OUT=bench/raw-p40timer bash bench/sweep.sh
    COLLECT_METRICS=1 METRIC_TIMERS=1 SPRING_DATASOURCE_HIKARI_MAXIMUM_POOL_SIZE=20 LEVELS=64 ROUNDS=3 DUR=10 TAG_POOL=p20timer OUT=bench/raw-p20timer bash bench/sweep.sh
    bash bench/digest-diff.sh

## 2026-12-13 包名重构验收

- 改动范围：`com.example.wry01.demostu` → `io.github.williampractice.sms`，`Repository` → `repository`
- 涉及文件：18 个 `.java`、3 个资源配置、README 目录树
- 提交：`6d0d327`
- 验收：`./scripts/smoke.sh` → **PASS=21 FAIL=0**
