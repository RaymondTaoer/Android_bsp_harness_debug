#!/usr/bin/env bash
# tests/smoke-harness.sh —— 当前分层布局下的只读冒烟测试
#
# 背景：旧的 tests/test-harness.sh 针对扁平 install.sh 布局，在当前
# features/.harness 分层布局下会直接返回 INCOMPLETE。本脚本在真实树上做
# 低成本的只读断言，作为日常/改动后的回归门。
#
# 不建库、不 sync、不改文件。预计 < 30s。
# 用法：bash features/.harness/tests/smoke-harness.sh
# 退出码：0 全 PASS；1 有 FAIL；3 数据不可用（INCOMPLETE）

set -uo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
BIN="$TESTS_DIR/../bin"
# shellcheck source=../lib/common.sh
source "$TESTS_DIR/../lib/common.sh"

PASS=0; FAIL=0; SKIP=0
ok()   { PASS=$((PASS + 1)); printf 'PASS  %s\n' "$1"; }
bad()  { FAIL=$((FAIL + 1)); printf 'FAIL  %s\n' "$1"; [[ -n "${2:-}" ]] && printf '      %s\n' "$2"; }
skip() { SKIP=$((SKIP + 1)); printf 'SKIP  %s\n' "$1"; }

ROOTS_TSV="$(query_roots_tsv 2>/dev/null || echo "$HARNESS_ROOT/features/.harness/codegraph-roots.tsv")"

# ---- 1. 路由表 ----
if [[ -s "$ROOTS_TSV" ]]; then
  leaf_count="$(awk -F'\t' '!/^#/ && NF>=5 {n++} END {print n+0}' "$ROOTS_TSV")"
  (( leaf_count > 0 )) && ok "路由表存在（${leaf_count} 个叶子库）" || bad "路由表没有叶子库"
else
  bad "路由表缺失：$ROOTS_TSV（先跑 cg-roots sync）"
  echo 'RESULT INCOMPLETE'; exit 3
fi

mapfile -t leaves < <(awk -F'\t' '!/^#/ && NF>=5 {print $5}' "$ROOTS_TSV" | sort -u)

# ---- 2. 每个叶子库有 .codegraph/codegraph.db ----
missing=0
for r in "${leaves[@]}"; do
  [[ -f "$HARNESS_ROOT/$r/.codegraph/codegraph.db" ]] || { missing=$((missing + 1)); echo "      缺库：$r"; }
done
(( missing == 0 )) && ok "全部 ${#leaves[@]} 个叶子库都有 codegraph.db" || bad "${missing} 个叶子库缺 codegraph.db"

# ---- 3. cg-route：注册路径命中，冷路径拒绝 ----
first="${leaves[0]}"
route_out="$(HARNESS_METRICS_DISABLE=1 timeout 20 bash "$BIN/cg-route" "$first" 2>&1)"; route_rc=$?
if (( route_rc == 0 )) && printf '%s' "$route_out" | grep -q '^mcp_arg:.*projectPath='; then
  ok "cg-route 命中：$first"
else
  bad "cg-route 未按预期命中：$first" "$(printf '%s' "$route_out" | head -3)"
fi
HARNESS_METRICS_DISABLE=1 timeout 20 bash "$BIN/cg-route" "kernel-5.10/drivers/scsi" >/dev/null 2>&1
(( $? == 1 )) && ok "cg-route 拒绝未登记冷路径" || bad "cg-route 未拒绝冷路径"

# ---- 4. cg-assert fresh：单库状态可判定 ----
fresh_out="$(timeout 30 bash "$BIN/cg-assert" fresh "$first" 2>&1)"; fresh_rc=$?
state="${fresh_out%%$'\t'*}"
if (( fresh_rc == 0 || fresh_rc == 1 )) && [[ "$state" == fresh || "$state" == stale ]]; then
  ok "cg-assert fresh 可判定：$state"
elif (( fresh_rc == 3 )); then
  skip "cg-assert fresh 数据不可用（库缺失/损坏）"
else
  bad "cg-assert fresh 异常（rc=$fresh_rc）" "$fresh_out"
fi

# ---- 5. SMB 标记与 guard 判定依据 ----
if [[ -f "$HARNESS_ROOT/features/.harness/.smb-tree" ]]; then
  ok "SMB 标记存在（guard 走只读适配器）"
else
  bad "缺少 features/.harness/.smb-tree（Windows guard 会误判为本地盘）"
fi

# ---- 6. context-budget ----
cb_out="$(timeout 30 bash "$BIN/context-budget" 2>&1)"
if printf '%s' "$cb_out" | grep -qE '^RESULT (PASS|WARN)$'; then
  ok "context-budget 常驻体积检查通过"
else
  bad "context-budget 失败" "$(printf '%s' "$cb_out" | tail -3)"
fi

# ---- 7. 适配器回归 ----
adapter_out="$(timeout 120 bash "$TESTS_DIR/test-smb-adapter.sh" 2>&1)"; adapter_rc=$?
if (( adapter_rc == 0 )) && printf '%s' "$adapter_out" | grep -q '^RESULT PASS'; then
  ok "SMB 适配器回归通过（$(printf '%s' "$adapter_out" | grep -c '^PASS') 项）"
else
  bad "SMB 适配器回归失败" "$(printf '%s' "$adapter_out" | tail -5)"
fi

# ---- 7b. metrics 回归 ----
metrics_out="$(timeout 180 bash "$TESTS_DIR/test-metrics.sh" 2>&1)"; metrics_rc=$?
if (( metrics_rc == 0 )) && printf '%s' "$metrics_out" | grep -q '^RESULT PASS'; then
  ok "metrics 回归通过（$(printf '%s' "$metrics_out" | grep -c '^PASS') 项）"
else
  bad "metrics 回归失败" "$(printf '%s' "$metrics_out" | tail -5)"
fi

# ---- 8. cg-audit 可运行（FAIL 由 audit 自己报告，不在 smoke 重复判失败）----
audit_out="$(timeout 180 bash "$BIN/cg-audit" --fast --skip-adapter 2>&1)"; audit_rc=$?
case "$audit_rc" in
  0) ok "cg-audit 可运行（$(printf '%s' "$audit_out" | grep '^SUMMARY' | head -1)）" ;;
  1) ok "cg-audit 可运行并报告 FAIL（见 cg-audit 输出）" ;;
  *) skip "cg-audit 未完成（rc=$audit_rc）" ;;
esac

echo "SUMMARY pass=$PASS fail=$FAIL skip=$SKIP"
if (( FAIL > 0 )); then
  echo 'RESULT FAIL'; exit 1
elif (( SKIP > 0 )); then
  echo 'RESULT INCOMPLETE'; exit 3
fi
echo 'RESULT PASS'; exit 0
