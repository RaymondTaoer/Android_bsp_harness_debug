#!/usr/bin/env bash
# tests/test-metrics.sh —— harness-metrics 回归（临时目录，不碰真实指标）
#
# 覆盖：record-verify/route/fallback/codegraph、report 汇总与百分比、
# PostToolUse hook 分类、cg-route 自记录（且 hook 不重复计数）。
set -uo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
BIN="$TESTS_DIR/../bin"
M="$BIN/harness-metrics"
[[ -x "$M" ]] || { echo "FAIL: 找不到 $M"; exit 1; }
command -v node >/dev/null 2>&1 || true

T="$(mktemp -d "${TMPDIR:-/tmp}/metrics-test.XXXXXX")" || exit 1
export HARNESS_METRICS_DIR="$T"
trap 'rm -rf "$T"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); printf 'PASS  %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf 'FAIL  %s\n' "$1"; [[ -n "${2:-}" ]] && printf '      %s\n' "$2"; }
has() { printf '%s' "$OUT" | grep -qF -- "$1"; }

# ---- 1. 直接记录 ----
bash "$M" record-verify boot-opt PASS 5 0 0 t >/dev/null
bash "$M" record-verify boot-opt INCOMPLETE 3 0 2 t >/dev/null
bash "$M" record-route hit device/rockchip >/dev/null
bash "$M" record-route hit system >/dev/null
bash "$M" record-route miss kernel-5.10/drivers/scsi >/dev/null
bash "$M" record-fallback ripgrep >/dev/null
bash "$M" record-fallback ripgrep >/dev/null
bash "$M" record-codegraph ok >/dev/null

OUT="$(bash "$M" report --all 2>&1)"
has 'Verify : total=2 PASS=1 FAIL=0 INCOMPLETE=1' && ok "verify 分布" || bad "verify 分布" "$OUT"
has 'incomplete=50.0%' && ok "INCOMPLETE 比例" || bad "INCOMPLETE 比例" "$OUT"
has 'Route  : total=3 hit=2 miss=1' && ok "route 命中/未命中" || bad "route 计数" "$OUT"
has 'hit_rate=66.7%' && ok "route 命中率" || bad "route 命中率" "$OUT"
has 'ripgrep_share=66.7%' && ok "ripgrep 占比" || bad "ripgrep 占比" "$OUT"

# ---- 2. hook 分类 ----
printf '%s' '{"tool_input":{"command":"rg -n DisplayPolicy frameworks"}}' | bash "$BIN/harness-metrics-hook"
printf '%s' '{"tool_input":{"command":"codegraph query -p /x Foo"}}' | bash "$BIN/harness-metrics-hook"
printf '%s' '{"tool_input":{"command":"cg-route device/rockchip"}}' | bash "$BIN/harness-metrics-hook"
OUT="$(bash "$M" report --all 2>&1)"
has 'codegraph_ok=2' && ok "hook 记录 codegraph" || bad "hook 记录 codegraph" "$OUT"
has 'ripgrep=3' && ok "hook 记录 ripgrep" || bad "hook 记录 ripgrep" "$OUT"
has 'Route  : total=3' && ok "hook 跳过 cg-route（不重复计数）" || bad "hook 重复计数 cg-route" "$OUT"

# ---- 3. cg-route 自记录 ----
# 【本地增强 2026-12-04】本用例需要真实源码树：cg-route 的 HARNESS_ROOT 取 bin/../../..，
# 框架仓内它指向仓库上一级、没有 features/harness.conf，device/rockchip 也不存在，
# route_for 必判 miss → 用例假红。装好的树里照常断言，不跳过。
TREE_ROOT="$(cd "$BIN/../../.." && pwd -P)"
if [[ -f "$TREE_ROOT/features/harness.conf" && -d "$TREE_ROOT/device" ]]; then
  HARNESS_METRICS_DIR="$T" bash "$BIN/cg-route" device/rockchip >/dev/null 2>&1
  OUT="$(bash "$M" report --all 2>&1)"
  has 'Route  : total=4 hit=3' && ok "cg-route 自记录 hit" || bad "cg-route 自记录" "$OUT"
else
  echo "SKIP  cg-route 自记录（框架仓无源码树：$TREE_ROOT/features/harness.conf 不存在）"
fi

# ---- 4. --today 可运行 ----
OUT="$(bash "$M" report --today 2>&1)"; rc=$?
(( rc == 0 )) && has 'Verify :' && ok "report --today" || bad "report --today（rc=$rc）" "$OUT"

echo "SUMMARY pass=$PASS fail=$FAIL"
(( FAIL == 0 )) && { echo 'RESULT PASS'; exit 0; }
echo 'RESULT FAIL'; exit 1
