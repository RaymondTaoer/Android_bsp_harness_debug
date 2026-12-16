#!/usr/bin/env bash
# tests/test-smb-adapter.sh —— codegraph-smb-mcp 的回归测试（纯只读、临时树）
#
# 覆盖 2026-12-03 加固点：
#   1. projectPath 必须恰好是路由表叶子库根（子目录/嵌套库/树外一律拒绝）；
#   2. 路由表缺失时 fail-closed，不猜库；
#   3. 未知工具给出 CLI 替代提示；
#   4. 单次输出有硬上限；
#   5. tools/list 只暴露 codegraph_explore。
#
# 不需要真实 codegraph：在 PATH 里放一个假 CLI 记录参数。
# 用法：bash features/.harness/tests/test-smb-adapter.sh [--keep]
# 退出码：0 全 PASS；1 有 FAIL；2 参数错

set -uo pipefail

KEEP=0
for arg in "$@"; do
  case "$arg" in
    --keep) KEEP=1 ;;
    -h|--help) sed -n '2,14p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "error: 未知参数 $arg" >&2; exit 2 ;;
  esac
done

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
ADAPTER="$REPO_DIR/bin/codegraph-smb-mcp"
[[ -f "$ADAPTER" ]] || { echo "FAIL: 找不到 $ADAPTER"; exit 1; }
command -v node >/dev/null 2>&1 || { echo "SKIP: 本机无 node（无法测 adapter）"; exit 0; }

T="$(mktemp -d "${TMPDIR:-/tmp}/smb-adapter.XXXXXX")" || exit 1
# Git Bash: node 是原生 Windows 程序，--root 会被 MSYS 转换而 JSON 里的 projectPath 不会，
# 导致两者解析到不同根。统一用 Windows 路径传参/读写，PATH 仍用 POSIX 形式。
if command -v cygpath >/dev/null 2>&1; then
  TP="$(cygpath -u "$T")"
  T="$(cygpath -m "$T")"
else
  TP="$T"
fi
cleanup() { (( KEEP == 1 )) && echo "保留临时目录：$T" || rm -rf "$T"; }
trap cleanup EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); printf 'PASS  %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf 'FAIL  %s\n' "$1"; [[ -n "${2:-}" ]] && printf '      %s\n' "$2"; }

# ---- fixture ----
mkdir -p "$T/features/.harness/bin" "$T/alpha/.codegraph" "$T/beta/.codegraph" \
  "$T/beta/nest/.codegraph" "$T/alpha/src" "$T/fakebin"
printf 'x' > "$T/alpha/.codegraph/codegraph.db"
printf 'x' > "$T/beta/.codegraph/codegraph.db"
printf 'x' > "$T/beta/nest/.codegraph/codegraph.db"
printf '# test route table\nalpha\tt\talpha/.codegraph\tunknown\talpha\nbeta\tt\tbeta/.codegraph\tunknown\tbeta\n' \
  > "$T/features/.harness/codegraph-roots.tsv"

cat > "$T/fakebin/codegraph" <<'EOF'
#!/bin/sh
echo "FAKE explore -p $3 ${4:-} ${5:-} ${6:-} ${7:-}"
case "$*" in
  *BIG*) head -c 200000 /dev/zero | tr '\0' 'x' ;;
esac
exit 0
EOF
chmod +x "$T/fakebin/codegraph"

# Windows 上适配器固定走 npm shim（不查 PATH），需要 Node 版假 CLI。
cat > "$T/fakebin/codegraph-shim.js" <<'EOF'
const a = process.argv.slice(2);
const i = a.indexOf("-p");
const project = i >= 0 ? a[i + 1] : "";
console.log("FAKE explore -p " + project + " " + a.join(" "));
if (a.includes("BIG")) process.stdout.write("x".repeat(200000));
EOF

call() { # call <tool> <json-args> [roots-tsv]
  local tool="$1" args="$2" tsv="${3:-$T/features/.harness/codegraph-roots.tsv}"
  printf '%s\n' \
    '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05"}}' \
    "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"tools/call\",\"params\":{\"name\":\"$tool\",\"arguments\":$args}}" \
    | PATH="$TP/fakebin:$PATH" CODEGRAPH_CLI_SHIM="$T/fakebin/codegraph-shim.js" HARNESS_ROOTS_TSV="$tsv" \
      HARNESS_METRICS_DIR="$T/metrics" \
      timeout 15 node "$ADAPTER" --root "$T" 2>/dev/null
}

has() { printf '%s' "$OUT" | tr '\\' '/' | tr -s '/' | grep -qF -- "$1"; }

# ---- 1. tools/list ----
OUT="$(printf '%s\n' '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}' \
  | timeout 15 node "$ADAPTER" --root "$T" 2>/dev/null)"
has '"codegraph_explore"' && ok "tools/list 暴露 codegraph_explore" || bad "tools/list 缺 codegraph_explore" "$OUT"
has '"codegraph_callers"' && bad "tools/list 不应暴露 codegraph_callers" || ok "tools/list 不暴露未实现的工具"

# ---- 2. 注册库根可查 ----
OUT="$(call codegraph_explore "{\"projectPath\":\"$T/alpha\",\"query\":\"foo\"}")"
has 'FAKE explore -p' && has "$T/alpha" && ok "注册库根被接受" || bad "注册库根被拒绝" "$OUT"
has '"isError":false' && ok "注册库查询 isError=false" || bad "注册库查询 isError 非 false" "$OUT"
has '--max-files 2' && ok "默认 maxFiles=2" || bad "默认 maxFiles 未生效" "$OUT"

# ---- 3. 子目录必须拒绝 ----
OUT="$(call codegraph_explore "{\"projectPath\":\"$T/alpha/src\",\"query\":\"foo\"}")"
has '"isError":true' && has 'must be the leaf-library root' \
  && ok "注册库子目录被拒绝" || bad "注册库子目录未被拒绝" "$OUT"

# ---- 4. 嵌套库必须拒绝（即使它自己有 .codegraph）----
OUT="$(call codegraph_explore "{\"projectPath\":\"$T/beta/nest\",\"query\":\"foo\"}")"
has '"isError":true' && has 'must be the leaf-library root' \
  && ok "嵌套 .codegraph 路径被拒绝" || bad "嵌套 .codegraph 路径未被拒绝" "$OUT"

# ---- 5. 树外必须拒绝 ----
OUT="$(call codegraph_explore '{"projectPath":"/tmp","query":"foo"}')"
has '"isError":true' && has 'outside the project root' \
  && ok "树外 projectPath 被拒绝" || bad "树外 projectPath 未被拒绝" "$OUT"

# ---- 6. 未登记路径必须拒绝 ----
OUT="$(call codegraph_explore "{\"projectPath\":\"$T/nope\",\"query\":\"foo\"}")"
has '"isError":true' && has 'unregistered path' \
  && ok "未登记路径被拒绝" || bad "未登记路径未被拒绝" "$OUT"

# ---- 7. 路由表缺失 fail-closed ----
OUT="$(call codegraph_explore "{\"projectPath\":\"$T/alpha\",\"query\":\"foo\"}" "$T/nonexistent.tsv")"
has '"isError":true' && has 'route table missing' \
  && ok "路由表缺失时 fail-closed" || bad "路由表缺失时未 fail-closed" "$OUT"

# ---- 8. 未知工具给 CLI 提示 ----
OUT="$(call codegraph_callers "{\"projectPath\":\"$T/alpha\",\"query\":\"foo\"}")"
has 'not exposed over SMB' && has 'codegraph callers' \
  && ok "未知工具给出 CLI 替代提示" || bad "未知工具缺少 CLI 提示" "$OUT"

# ---- 9. 输出硬上限 ----
OUT="$(call codegraph_explore "{\"projectPath\":\"$T/alpha\",\"query\":\"BIG\"}")"
has 'output truncated' && ok "超大输出被截断" || bad "超大输出未截断" "$(printf '%s' "$OUT" | head -c 300)"

echo "SUMMARY pass=$PASS fail=$FAIL"
(( FAIL == 0 )) && { echo 'RESULT PASS'; exit 0; }
echo 'RESULT FAIL'; exit 1
