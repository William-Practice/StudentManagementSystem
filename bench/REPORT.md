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
- Warm-up: 3 seconds at concurrency 16, followed by a 2-second pause.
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

**Connection-pool use.** After warm-up, Hikari reported `active=0`, `total=20`, and `max=20`; total connections must not be interpreted as active use. The three concurrency-64 rounds produced 300 active-connection samples: mean 11.75, range 4-20, with 22 samples (7.33%) at the pool limit. The pool was not continuously saturated, but database or pool pressure cannot be ruled out. These measurements do not support the earlier claim that serialization, rather than database access, was the bottleneck.

The defensible conclusion is limited to the measured knee: under this protocol, concurrency 16 had the highest mean throughput, and additional concurrency increased tail latency without increasing throughput. Isolating the limiting component requires at least Hikari pending-connection samples and database query-time measurements.

## Hikari Pool-Size A/B Follow-up (2026-11-28)

This follow-up changes only the bench-profile Hikari maximum from 20 to 40; the minimum remains 20. The runner, endpoint, CPU affinity, JVM flags, concurrency order, duration, and three-round protocol are the same as the instrumented sweep above. The formal pool-40 raw outputs are under [`raw-20261128-pool40-full/`](raw-20261128-pool40-full/).

An earlier pool-40 pilot started directly at concurrency 16. Its first round was not comparable with the pool-20 run because it omitted the preceding 1/2/4/8 levels that had provided additional JIT warm-up. That pilot is retained under [`raw-20261128-pool40/`](raw-20261128-pool40/) but excluded from this table.

| Concurrency | Pool 20 QPS | Pool 40 QPS | QPS delta | Pool 20 P99 ms | Pool 40 P99 ms | P99 delta |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 16 | 26,146 | 25,472 | -2.58% | 1.54 | 1.78 | +16.05% |
| 32 | 25,836 | 25,852 | +0.06% | 10.55 | 3.18 | -69.85% |
| 64 | 24,376 | 24,646 | +1.10% | 23.04 | 21.80 | -5.35% |

All pool-40 requests returned 2xx/3xx responses. At concurrency 64, 300 Hikari active-connection samples had a mean of 27.34 and a range of 1-38; none reached the configured maximum of 40. Increasing the pool limit coincided with a large P99 reduction at concurrency 32, while throughput remained effectively unchanged. At concurrency 64, however, the P99 reduction was small and the pool never reached 40, so the old 20-connection limit was not the sole cause of the remaining tail latency. Thermal-throttle counters also increased during this run, so these local A/B results should not be generalized beyond the recorded protocol.
