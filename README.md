# exprcore benchmarks

Benchmark scripts and recorded results for [TiloRC/exprcore](https://github.com/TiloRC/exprcore).

| Path | What it is |
|---|---|
| `bench/bench_construct.py` | The operations: construction, equality, hashing, sorting, a dict keyed by expressions, `normalise`, and resident bytes per expression |
| `bench/compare.py` | Times two or more versions, alternating them in one invocation; a fresh process per measurement; prints a table of median ratios, writes `--csv` and the per-round `--output` JSON |
| `bench/quick_from_full.py` | Recomputes what the quick profile would have reported from the per-round JSON of a full run |
| `container/Dockerfile`, `container/run.sh` | Build base and head in one image (Python image pinned by digest, rustc 1.98.1, maturin 1.16.0, the repository's release profile) and run `compare.py` on one pinned CPU |
| `results/` | One CSV and one per-round JSON per run |

## Rule

A change to the hashing, equality, ordering or construction code in exprcore's core is measured with the quick profile on pareto1 against the commit it is based on. The CSV and JSON are committed to `results/` here and the pull request links to them. The full profile is for changes that could affect everything, such as the layout of an expression or the build, and for confirming a surprising quick result.

## Commands

From a clone of this repository on pareto1, with a clone of exprcore at `EXPRCORE`:

```bash
# quick: 11 operations, 5 rounds; about 2 minutes of measurement, plus 1-3 minutes to build the image
machine run pareto1 --quiet -r "exprcore benchmark, quick" -- \
  container/run.sh EXPRCORE BASE HEAD ~/dev/exprcore-bench-work quick

# full: 25 operations, 20 rounds; about 19 minutes of measurement, plus the build
machine run pareto1 --quiet -r "exprcore benchmark, full" -- \
  container/run.sh EXPRCORE BASE HEAD ~/dev/exprcore-bench-work full
```

`run.sh` pins CPU 4 (a P-core) through `bench-container`; `BENCH_CPU` overrides it. Extra arguments go to `compare.py`. The two profiles measure each operation the same way (5 repeats of about 0.1 s, the minimum taken, a fresh process for each measurement, base and head alternating), so a quick row and a full row for the same operation and commits differ only in the number of rounds behind them.

One measurement takes about 1.1 s on pareto1: about 0.05 s to start Python, import exprcore and build the inputs, and the rest in `timeit` (calibration, one warm-up of 0.1 s, five repeats of 0.1 s). A resident-bytes measurement takes about 0.15 s. A full round is about 56 s; a quick round about 23 s.

Without the container, against two checkouts whose core is built in the tree (`uv venv && uvx maturin develop -r` in each):

```bash
python bench/compare.py base=/path/to/exprcore-base head=/path/to/exprcore-head --profile quick --csv out.csv --output out.json
```

`compare.py` finds exprcore only through each `label=path` (it runs every measurement with `PYTHONPATH=path`), so it can be run from anywhere. This was checked by running it from outside both trees against checkouts of `2116f13` and `6179327`.

## Machine

pareto1: Intel Core i5-13600T, CPU 4 (P-core), `intel_pstate` with governor `powersave`, energy preference `balance_performance`, turbo on (up to 4.8 GHz), Linux 7.2.8-arch1-2. Image `python@sha256:e48f59cdba69a3cbd9ed2cf0f348d90d45a8d350d98134cf1070bc106ee9ed90` (Python 3.13.18). Each run held a quiet lease on the whole machine.

## Results files

`results/<UTC start>-<machine>-<head commit>-<profile>.csv`, with a `.json` of the same name holding every per-round value. Files are only added, never rewritten. Each CSV row is one operation and one version: `median`, `min` and `max` over the rounds of the per-round minimum (`unit` is ns, or bytes), the ratio to the first version (median and range of the per-round ratios), `profile`, `rounds`, `repeats`, and the run's date, machine, CPU model, pinned CPU, kernel, Python, image, rustc and command.

The three files from 9 December 2026 predate `--profile`. They have no `-<profile>` suffix and no `profile` column, and they cover every operation of the time. That is the full profile, plus five "in the core" operations in the `70f8828` runs that were later removed from exprcore.

## Latest: exprcore PR 157, `2116f13` against `6179327`

[`results/2026-12-09T0303Z-pareto1-6179327.csv`](results/2026-12-09T0303Z-pareto1-6179327.csv): every operation, 20 rounds, 5 repeats, 0.1 s target.

| Operation | 2116f13 | 6179327 | 6179327 / 2116f13, median (range) |
|---|---|---|---|
| Add(x, y, z) | 106.8 ns | 118.8 ns | 1.114 (1.098-1.125) |
| x + y | 118.2 ns | 125.2 ns | 1.060 (1.051-1.065) |
| x * y | 117.8 ns | 125.2 ns | 1.063 (1.045-1.071) |
| x < y | 116.5 ns | 124.6 ns | 1.070 (1.061-1.152) |
| sin(x) * y < z | 328.0 ns | 346.8 ns | 1.057 (1.022-1.094) |
| Eq(x + y, z).lhs | 575.1 ns | 597.1 ns | 1.038 (1.026-1.045) |
| a == b, 90 nodes deep | 2183.4 ns | 1340.8 ns | 0.614 (0.606-0.627) |
| hash(a), 90 nodes deep | 21.6 ns | 21.3 ns | 0.980 (0.887-1.055) |
| NumberKind("x") | 81.7 ns | 87.3 ns | 1.070 (1.063-1.074) |
| NumberKind(3) | 93.0 ns | 117.3 ns | 1.260 (1.254-1.271) |
| NumberKind(Fraction(1, 2)) | 236.3 ns | 245.2 ns | 1.040 (1.026-1.064) |
| NumberKind(Fraction(4, 2)) | 161.0 ns | 184.7 ns | 1.151 (1.124-1.165) |
| x + 1 | 226.8 ns | 262.0 ns | 1.156 (1.148-1.163) |
| x * half + 2 | 639.7 ns | 703.3 ns | 1.100 (1.065-1.120) |
| repr of a sum of x, 2 rationals and 8 integers | 1415.1 ns | 1422.0 ns | 1.003 (0.982-1.025) |
| sum of 1000 terms with +, per term | 120.8 ns | 125.9 ns | 1.042 (0.963-1.060) |
| sort 200 polynomial terms | 192.0 µs | 77.3 µs | 0.403 (0.397-0.408) |
| sort 200 terms sharing a long prefix | 246.7 µs | 164.4 µs | 0.665 (0.654-0.677) |
| sort 50 left-nested sums 40 deep | 316.3 µs | 316.3 µs | 0.998 (0.990-1.007) |
| sort 200 polynomial terms with rational coefficients | 860.7 µs | 831.1 µs | 0.964 (0.910-1.032) |
| dict of 1000 terms, per insert and lookup of a twin | 101.7 ns | 87.3 ns | 0.862 (0.837-0.878) |
| == of equal 1500-node trees built separately | 22.0 µs | 16.4 µs | 0.745 (0.733-0.758) |
| normalise a sum of 100 polynomial terms | 2.83 ms | 2.69 ms | 0.950 (0.905-1.043) |
| resident bytes per x * y, 200000 kept | 176.8 B | 192.7 B | 1.090 (1.090-1.090) |
| resident bytes per Mul(3, x**5, z), 100000 kept | 579.5 B | 643.5 B | 1.110 (1.110-1.110) |

Earlier commits of the same PR are in `results/` (`70f8828`, two runs 40 minutes apart, whose medians agree within 0.01).

## The quick profile against the full one

`python bench/quick_from_full.py results/2026-12-09T*.json` takes the quick operations and the first 5 rounds of each full run, which is what a quick run would have measured if it had run at the same time. For `6179327`:

| Operation | Full, 20 rounds | Quick subset, 5 rounds |
|---|---|---|
| Add(x, y, z) | 1.114 (1.098-1.125) | 1.116 (1.108-1.125) |
| x * y | 1.063 (1.045-1.071) | 1.065 (1.061-1.070) |
| NumberKind(3) | 1.260 (1.254-1.271) | 1.267 (1.255-1.268) |
| x + 1 | 1.156 (1.148-1.163) | 1.158 (1.150-1.161) |
| a == b, 90 nodes deep | 0.614 (0.606-0.627) | 0.614 (0.611-0.627) |
| == of equal 1500-node trees built separately | 0.745 (0.733-0.758) | 0.748 (0.744-0.758) |
| dict of 1000 terms, per insert and lookup of a twin | 0.862 (0.837-0.878) | 0.866 (0.849-0.878) |
| sort 200 polynomial terms | 0.403 (0.397-0.408) | 0.403 (0.400-0.404) |
| sort 200 terms sharing a long prefix | 0.665 (0.654-0.677) | 0.667 (0.654-0.677) |
| sort 200 polynomial terms with rational coefficients | 0.964 (0.910-1.032) | 0.967 (0.959-1.032) |
| resident bytes per x * y, 200000 kept | 1.090 (1.090-1.090) | 1.090 (1.090-1.090) |

Across the three full runs (33 operation-run pairs), the largest difference between the quick-subset median ratio and the full median ratio is 0.008. A real quick run differs in one more way: the operations left out are not run in between.

## Not measured

Free-threaded Python, Python versions other than 3.13, other machines (an earlier, informal run on an ARM board is not recorded here), and peak memory of real workloads. Simplification in exprcore is still Python, so `normalise` shows only what the core contributes.
