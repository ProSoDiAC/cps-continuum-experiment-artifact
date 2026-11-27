#!/usr/bin/env bash
# RQ2b: transition zone (cloud, 80 and 90 ms, loss 0/1%, 5 repetitions = 20 runs, about 2 h). Creates real VMs on SLICES.
#   tmux new -d -s rq2b 'bash scripts/run_transition.sh'
# A second attempt resumes: completed runs are skipped.
set -u
cd "$(dirname "$0")/.."
export PYTHONPATH=.:orchestrator
OUT=experiments/rq2b; EXP=fom2-rq2b; LOG=experiments/run_rq2b.log
say() { echo "[$(date '+%F %T')] $*" | tee -a "$LOG"; }
[ -z "$(git status --porcelain -- orchestrator workload descriptor analysis)" ] || { say "ERROR: uncommitted code"; exit 1; }
slices experiment list >/dev/null 2>&1 || { say "ERROR: slices-cli not authenticated (slices login)"; exit 1; }
ssh -o BatchMode=yes -o ConnectTimeout=10 edge-host 'sudo -n tc -V >/dev/null' || { say "ERROR: edge host unreachable"; exit 1; }
[ ! -e "$OUT" ] || { say "ERROR: $OUT already exists"; exit 1; }
mkdir -p experiments/logs
for attempt in 1 2; do
  python3 -m orchestrator run experiments/descriptors/rq2b.yaml --backend slices --real --lease 4h --seed 1 \
      --experiment "$EXP" --out "$OUT" >> experiments/logs/rq2b.log 2>&1
  n=$(ls -d "$OUT"/traffic*/ 2>/dev/null | wc -l)
  say "attempt $attempt: exit $?, run $n/20"
  [ "$n" = 20 ] && break
  sleep 60
done
say "residual resources: $(SLICES_EXPERIMENT=$EXP slices bi list 2>&1 | grep -cE 'edge|fog|cloud')"
slices experiment delete "$EXP" --force >> "$LOG" 2>&1 || say "warning: delete failed (it expires by itself)"
say "done"
