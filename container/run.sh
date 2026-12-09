#!/bin/bash
# usage: container/run.sh EXPRCORE_CLONE BASE HEAD WORKDIR [quick|full] [compare.py options]
# Builds BASE and HEAD of an exprcore clone in one image, runs bench/compare.py
# with the profile (default quick) on one pinned CPU with bench-container, and
# copies the CSV and the per-round JSON to results/.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
clone=$1
base=$(git -C "$clone" rev-parse "$2^{commit}")
head=$(git -C "$clone" rev-parse "$3^{commit}")
work=$(mkdir -p "$4" && cd "$4" && pwd)
profile=${5:-quick}
shift $(( $# < 5 ? $# : 5 ))
machine=$(cat /etc/hostname)
stamp=$(date -u +%Y-%m-%dT%H%MZ)

ctx="$work/ctx-${base:0:7}-${head:0:7}"
rm -rf "$ctx"
mkdir -p "$ctx/base" "$ctx/head"
git -C "$clone" archive "$base" | tar -x -C "$ctx/base"
git -C "$clone" archive "$head" | tar -x -C "$ctx/head"
cp -r "$here/bench" "$ctx/bench"
cp "$here/container/Dockerfile" "$ctx/Dockerfile"

tag="exprcore-bench:${base:0:7}-${head:0:7}"
bench-container build "$tag" "$ctx"
image=$(docker image inspect "$tag" --format '{{.Id}}')
python_image=$(sed -n 's/^ARG PY=//p' "$ctx/Dockerfile")
toolchain="$(docker run --rm "$image" cat /opt/rustc-version), $(docker run --rm "$image" cat /opt/maturin-version), --release"

name="$stamp-$machine-${head:0:7}-$profile"
out="$work/results/$name"
mkdir -p "$out"
BENCH_CPU=${BENCH_CPU:-4} BENCH_RESULTS_DIR="$out" bench-container run "$image" "$work" -- \
  python /opt/bench/compare.py base=/opt/base head=/opt/head \
  --profile "$profile" --repeats 5 --target 0.1 "$@" \
  --output /results/compare.json --csv /results/run.csv \
  --commit "base=$base" --commit "head=$head" --machine "$machine" \
  --image "$python_image in $image" --rustc "$toolchain"
cp "$out/run.csv" "$here/results/$name.csv"
cp "$out/compare.json" "$here/results/$name.json"
echo "$here/results/$name.csv"
