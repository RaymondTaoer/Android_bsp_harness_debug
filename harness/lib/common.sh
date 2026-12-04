#!/usr/bin/env bash
# features/.harness/lib/common.sh
# 共用函数。纯 bash + git + coreutils：**不依赖 python3 / jq**，
# 以便在 Windows Git Bash 与 Linux 构建宿主上行为一致。
#
# 约定：
#   - HARNESS_ROOT 默认由本文件位置推导（features/.harness/lib -> 上三级）。
#   - 所有内部比较使用归一化路径（正斜杠、无尾斜杠）。
#   - 传给 codegraph 的路径必须经 to_native 转换（Windows 下 /y/x -> Y:/x）。
#
# 用法（在脚本中）：
#   source "$(dirname "$0")/../lib/common.sh"

set -u

HARNESS_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P)"

norm_path() {
  local p="${1//\\//}"
  while [[ "$p" == */ && "$p" != "/" ]]; do p="${p%/}"; done
  printf '%s\n' "$p"
}

# Git Bash / Cygwin 下把 Windows 盘符路径 Y:/foo 转成 /y/foo。
# to_native 的逆运算：路由前缀匹配（route_for）用的是 HARNESS_ROOT（/y/... 形式），
# 若入参保持 Y:/... 形式则前缀永远对不上，绝对路径形式的调用会全部路由失败。
to_msys() {
  local p
  p="$(norm_path "$1")"
  case "$(uname -s 2>/dev/null || echo unknown)" in
    MINGW*|MSYS*|CYGWIN*)
      if [[ "$p" =~ ^([A-Za-z]):/(.*)$ ]]; then
        printf '/%s/%s\n' "$(printf '%s' "${BASH_REMATCH[1]}" | tr '[:upper:]' '[:lower:]')" "${BASH_REMATCH[2]}"
      else
        printf '%s\n' "$p"
      fi
      ;;
    *)
      printf '%s\n' "$p"
      ;;
  esac
}

# 物理路径归一化（**两边都要过这一关**）。
#
# 【坑，实测踩过两次】Git Bash / MSYS 下同一目录有多种写法，且 `cd` 会"记住"你进门的写法：
#   /y/some/tree            ==  Y:/some/tree
#   /tmp/x                  ==  C:/Users/<u>/AppData/Local/Temp/x
# `cd C:\...\Temp/x && pwd -P`  ->  /tmp/x
# `cd /c/Users/.../Temp/x && pwd -P` -> /c/Users/.../Temp/x   （同一目录，两种输出）
# 只用 to_msys 或只用 cd+pwd -P 都会让「树根」和「入参」落到不同分支 → 前缀永不匹配 →
# 报「未登记的路径：<自己树里的路径>」。
#
# 解法：用 cygpath -w（POSIX→Windows）再 to_msys 回到 /c/... 形式，两个方向都收敛到同一写法。
# 没有 cygpath（Linux/macOS）时退化为 to_msys，行为不变。
canon_path() {
  local p w
  p="$(norm_path "$1")"
  case "$p" in
    /*|[A-Za-z]:/*) : ;;
    *) p="$(norm_path "$PWD")/$p" ;;
  esac
  p="$(norm_path "$p")"
  if command -v cygpath >/dev/null 2>&1; then
    w="$(cygpath -w "$p" 2>/dev/null || true)"
    [[ -n "$w" ]] && p="$(norm_path "$w")"
  fi
  to_msys "$p"
}

# Query-side cache for the generated route table. On SMB, reading the shared
# file on every cg-route call costs seconds. The cache is local to the client
# and refreshed at most every five minutes or when cg-roots/sync changes it.
query_roots_tsv() {
  local cache_dir cache meta age now remote_mtime tmp
  source_is_network_fs "$HARNESS_ROOT" || { printf '%s\n' "$ROOTS_TSV"; return 0; }
  if [[ -n "${LOCALAPPDATA:-}" ]]; then
    cache_dir="$LOCALAPPDATA/rk3562-harness-cache"
  else
    cache_dir="${XDG_CACHE_HOME:-${TMPDIR:-/tmp}}/rk3562-harness-cache"
  fi
  cache="$cache_dir/codegraph-roots.tsv"
  meta="$cache.mtime"
  mkdir -p "$cache_dir" 2>/dev/null || { printf '%s\n' "$ROOTS_TSV"; return 0; }
  now="$(date +%s)"
  age=-1
  if [[ -f "$cache" ]]; then
    age=$(( now - $(stat_mtime "$cache" || echo 0) ))
  fi
  if (( age >= 0 && age < 300 )); then
    printf '%s\n' "$cache"
    return 0
  fi
  remote_mtime="$(stat_mtime "$ROOTS_TSV" 2>/dev/null || echo 0)"
  if [[ -f "$cache" && -f "$meta" ]] && [[ "$(cat "$meta" 2>/dev/null)" == "$remote_mtime" ]]; then
    touch "$cache" 2>/dev/null || true
    printf '%s\n' "$cache"
    return 0
  fi
  tmp="$cache.tmp.$$"
  if cp "$ROOTS_TSV" "$tmp" 2>/dev/null; then
    mv -f "$tmp" "$cache"
    printf '%s\n' "$remote_mtime" > "$meta"
    printf '%s\n' "$cache"
  else
    rm -f "$tmp" 2>/dev/null || true
    printf '%s\n' "$ROOTS_TSV"
  fi
}

abs_path() {
  canon_path "$1"
}

# Git Bash / Cygwin 下把 /y/foo 转成 Y:/foo，供 Windows 原生程序（codegraph）使用。
to_native() {
  local p
  p="$(norm_path "$1")"
  case "$(uname -s 2>/dev/null || echo unknown)" in
    MINGW*|MSYS*|CYGWIN*)
      if [[ "$p" =~ ^/([A-Za-z])/(.*)$ ]]; then
        printf '%s:/%s\n' "$(printf '%s' "${BASH_REMATCH[1]}" | tr '[:lower:]' '[:upper:]')" "${BASH_REMATCH[2]}"
      else
        printf '%s\n' "$p"
      fi
      ;;
    *)
      printf '%s\n' "$p"
      ;;
  esac
}

stat_mtime() {
  [[ -f "$1" ]] || return 1
  if stat -c %Y "$1" >/dev/null 2>&1; then stat -c %Y "$1"; else stat -f %m "$1"; fi
}

# 返回 0 表示路径位于网络文件系统。Windows 的 Y:/Z: SMB 映射和 Linux 的
# CIFS/NFS 挂载都应在服务器本地建库，不能让客户端 watcher/init 写索引。
source_is_network_fs() {
  local path abs fs
  path="${1:-$PWD}"
  if [[ ! -d "$path" ]]; then
    path="$(dirname "$path")"
  fi
  abs="$(abs_path "$path")"
  fs="$(
    awk -v path="$abs" '
      function unesc(s) { gsub(/\\040/, " ", s); return s }
      {
        mount=unesc($2)
        if (path==mount || index(path, mount "/")==1) {
          if (length(mount)>best) {best=length(mount); fs=tolower($3)}
        }
      }
      END {print fs}
    ' /proc/mounts 2>/dev/null
  )"
  case "$fs" in
    smbfs|cifs|nfs|nfs4|sshfs|9p) return 0 ;;
    *) return 1 ;;
  esac
}

network_fs_type() {
  local path abs
  path="${1:-$PWD}"
  [[ -d "$path" ]] || path="$(dirname "$path")"
  abs="$(abs_path "$path")"
  awk -v path="$abs" '
    function unesc(s) { gsub(/\\040/, " ", s); return s }
    {
      mount=unesc($2)
      if (path==mount || index(path, mount "/")==1) {
        if (length(mount)>best) {best=length(mount); fs=$3}
      }
    }
    END {print fs}
  ' /proc/mounts 2>/dev/null
}

fmt_epoch() {
  local e="${1:-}"
  [[ "$e" =~ ^[0-9]+$ ]] || { printf -- '-\n'; return 0; }
  date -d "@$e" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date -r "$e" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || printf '%s\n' "$e"
}

# git 包装：SMB 共享会触发 dubious ownership，这里统一放行（每次调用显式 -c）。
git_q() {
  git -c safe.directory='*' -c core.quotepath=false "$@" 2>/dev/null
}

git_head_commit() {
  git_q -C "$1" rev-parse --short=12 HEAD 2>/dev/null || true
}

git_head_epoch() {
  git_q -C "$1" log -1 --format=%ct 2>/dev/null || true
}

git_branch() {
  git_q -C "$1" symbolic-ref --quiet --short HEAD 2>/dev/null || echo DETACHED
}

git_dirty() {
  local out
  out="$(git_q -C "$1" status --porcelain 2>/dev/null | head -n 1)"
  [[ -n "$out" ]] && echo 1 || echo 0
}

# ---- 超时封装（网络盘 / 大库必需） ----
#
# 背景：源码树放在网络盘（Samba / 映射盘）上时，工作树动辄 50 万+ 文件，
# `git status --porcelain` 要对每个文件做 stat 比对 —— 实测单仓 >200s 未完成，
# 会把 check-drift / feature-state / prepare-feature 整体挂死。
# 因此凡是可能变慢的 git / codegraph 调用都走下面的包装，并显式处理超时返回值。

# git 命令的超时包装。
# 用法：git_to <秒数> <git 子命令...>
#   返回码：0 正常；124 超时（调用方应降级处理，不得当作"干净"或"脏"）
git_to() {
  local secs="$1"; shift
  local out
  if [[ "$secs" =~ ^[0-9]+$ ]] && (( secs > 0 )); then
    out="$(timeout "$secs" bash -c 'git -c safe.directory="*" -c core.quotepath=false "$@"' _ "$@" 2>/dev/null)"
  else
    out="$(git_q "$@" 2>/dev/null)"
  fi
  local rc=$?
  printf '%s' "$out"
  return $rc
}

# git status --porcelain 的超时版（用于脏检查）。
# 输出：0=干净  1=有改动  124=超时未判定
git_dirty_to() {
  local secs="$1" repo="$2" path="${3:-}"
  local out
  if [[ -n "$path" && "$path" != "." ]]; then
    out="$(git_to "$secs" -C "$repo" status --porcelain -- "$path")"
  else
    out="$(git_to "$secs" -C "$repo" status --porcelain)"
  fi
  local rc=$?
  if (( rc == 124 )); then
    printf '124\n'
  elif [[ -n "$out" ]]; then
    printf '1\n'
  else
    printf '0\n'
  fi
}

# codegraph query 的超时封装。
#
# 关键设计：
#   ① 用 `timeout -s KILL`（不是默认 SIGTERM）—— codegraph 不响应 TERM，
#      用 SIGTERM 会留下孤儿 node 进程持续占 I/O（实测一次 env --probe 积压 42 个）。
#      实测连续 3 次 -s KILL 调用后 node 进程数零增长。
#   ② **不按进程名清理**（曾用 taskkill /IM node.exe，会误杀调用方自身的
#      node 进程 —— MCP 服务与主进程）。需要时按 PID 精确杀，见 _kill_tree。
#   ③ 不写临时文件（网络盘上 rm 会触发 safe-delete 拦截）。
#
# 用法：codegraph_query_to <秒数> <projectPath>
#   返回：0 正常；137/124 超时（-s KILL 超时返回 137，不是 124）
codegraph_query_to() {
  local secs="$1" proj="$2"
  local out rc
  out="$(timeout -s KILL "$secs" codegraph query -p "$proj" -l 1 "__cg_probe__" 2>&1)"
  rc=$?
  printf '%s' "$out"
  return $rc
}

# codegraph files 的超时封装（同上）。
codegraph_files_to() {
  local secs="$1" proj="$2"
  local out rc
  out="$(timeout -s KILL "$secs" codegraph files -p "$proj" 2>&1)"
  rc=$?
  printf '%s' "$out"
  return $rc
}

# 任意 codegraph 子命令的超时封装（query / impact / node / callers ...）。
# 用法：codegraph_to <秒> <projectPath> <子命令> [参数...]
# 返回：0 正常；137/124 超时（-s KILL 返回 137）；其它为 codegraph 自身退出码。
codegraph_to() {
  local secs="$1" proj="$2"; shift 2
  local out rc
  if [[ "$secs" =~ ^[0-9]+$ ]] && (( secs > 0 )) && command -v timeout >/dev/null 2>&1; then
    out="$(timeout -s KILL "$secs" codegraph "$1" -p "$proj" "${@:2}" 2>&1)"
  else
    out="$(codegraph "$1" -p "$proj" "${@:2}" 2>&1)"
  fi
  rc=$?
  printf '%s' "$out"
  return $rc
}

# 按 PID 杀进程树（精确，不误伤其它 node 进程）。
_kill_tree() {
  local pid="$1"
  [[ -n "$pid" ]] || return 0
  local osname
  osname="$(uname -s 2>/dev/null || echo unknown)"
  case "$osname" in
    MINGW*|MSYS*|CYGWIN*)
      taskkill //F //T //PID "$pid" >/dev/null 2>&1 || true
      ;;
    *)
      pkill -P "$pid" >/dev/null 2>&1 || true
      kill -TERM "$pid" >/dev/null 2>&1 || true
      ;;
  esac
}

# 输出：dir<TAB>mcp<TAB>db_rel<TAB>langs<TAB>db_root
# 返回：0 命中；1 不属于任何已登记一级根；2 路由表缺失；3 目标是树根本身
route_for() {
  local target best="" best_len=-1
  local dir mcp db langs dbroot prefix len
  target="$(abs_path "$1")"
  [[ "$target" == "$HARNESS_ROOT" ]] && return 3
  [[ -f "$ROOTS_TSV" ]] || return 2
  while IFS=$'\t' read -r dir mcp db langs dbroot || [[ -n "${dir:-}" ]]; do
    [[ -z "${dir:-}" || "$dir" == \#* ]] && continue
    dir="${dir//\\//}"
    while [[ "$dir" == */ && "$dir" != "/" ]]; do dir="${dir%/}"; done
    prefix="$HARNESS_ROOT/$dir"
    if [[ "$target" == "$prefix" || "$target" == "$prefix"/* ]]; then
      len=${#prefix}
      if (( len > best_len )); then
        best_len=$len
        best="$dir"$'\t'"$mcp"$'\t'"$db"$'\t'"$langs"$'\t'"$dbroot"
      fi
    fi
  done < "$ROOTS_TSV"
  [[ -n "$best" ]] || return 1
  printf '%s\n' "$best"
}

# 库新鲜度：db mtime 与"该 db 根最近一次提交"比较。
# 输出：<state><TAB><detail>，state ∈ fresh|stale|missing|unknown
db_status() {
  local dbroot="$1" db mtime last detail
  db="$HARNESS_ROOT/$dbroot/.codegraph/codegraph.db"
  if [[ ! -f "$db" ]]; then
    printf 'missing\t%s\n' "$db"
    return 0
  fi
  mtime="$(stat_mtime "$db" || true)"
  last="$(git_head_epoch "$HARNESS_ROOT/$dbroot" || true)"
  if [[ -z "$mtime" || -z "$last" ]]; then
    printf 'unknown\tdb_mtime=%s last_commit=%s\n' "${mtime:--}" "${last:--}"
    return 0
  fi
  detail="HEAD-only db_mtime=$(fmt_epoch "$mtime") last_commit=$(fmt_epoch "$last")"
  if (( mtime >= last )); then
    printf 'fresh\t%s\n' "$detail"
  else
    printf 'stale\t%s\n' "$detail"
  fi
}

# ---- 轻量度量（本地 TSV，不进上下文、不进 git） ----
#
# 事件表：epoch<TAB>iso<TAB>host<TAB>event<TAB>feature<TAB>result<TAB>pass<TAB>fail<TAB>skip<TAB>value<TAB>note
# 用途：验收 RESULT 分布 / INCOMPLETE 比例、cg-route 命中率、codegraph 与 ripgrep 使用量。
# 写失败绝不影响主流程；HARNESS_METRICS_DISABLE=1 可关闭。
#
# 【合并记录 2026-12-04】函数体取自上游同名实现。上游同时对 canon_path() 做了
# “/x/ 开头的盘符路径跳过 cygpath”的改动，本地**未采纳**：那会让 /y/... 与 Y:/...、
# C:/Users/.../Temp 与 /tmp 重新分叉，路由前缀永不匹配。canon_path() 保持本地实现。
metrics_record() {
  [[ "${HARNESS_METRICS_DISABLE:-0}" == "1" ]] && return 0
  local event="${1:-}" feature="${2:-}" result="${3:-}"
  local pass="${4:-}" fail="${5:-}" skip="${6:-}" note="${7:-}"
  local dir f epoch iso host
  dir="${HARNESS_METRICS_DIR:-$HARNESS_ROOT/features/.harness/.state/metrics}"
  f="$dir/events.tsv"
  mkdir -p "$dir" 2>/dev/null || return 0
  if [[ ! -f "$f" ]]; then
    printf 'epoch\tiso\thost\tevent\tfeature\tresult\tpass\tfail\tskip\tvalue\tnote\n' \
      > "$f" 2>/dev/null || return 0
  fi
  epoch="$(date +%s 2>/dev/null || echo 0)"
  iso="$(date '+%Y-%m-%dT%H:%M:%S%z' 2>/dev/null || echo -)"
  host="$(uname -n 2>/dev/null || echo unknown)"
  note="${note//$'\t'/ }"
  note="${note//$'\r'/ }"
  note="${note//$'\n'/ }"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t1\t%s\n' \
    "$epoch" "$iso" "$host" "$event" "$feature" "$result" \
    "$pass" "$fail" "$skip" "$note" >> "$f" 2>/dev/null || true
  return 0
}

feature_from_env_or_file() {
  local f="${FEATURE_NAME:-}"
  if [[ -z "$f" && -f "$HARNESS_ROOT/features/CURRENT_FEATURE" ]]; then
    IFS= read -r f < "$HARNESS_ROOT/features/CURRENT_FEATURE" || true
  fi
  printf '%s\n' "${f//[[:space:]]/}"
}

valid_feature_name() {
  local LC_ALL=C
  [[ "${1:-}" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]
}

# ---- 变量初始化必须放在函数定义之后 ----
# 【坑】HARNESS_ROOT 必须与 abs_path() 的输出形态一致（Git Bash 下统一成 /y/...），
# 否则 `--tree Y:\path\to\tree`、`mktemp -d` 返回的 `C:\Users\...\Temp/x` 这类入参
# 会被 to_msys 变成 /y/...、/c/...，而 HARNESS_ROOT 仍是盘符形式 → 前缀永不匹配，
# 表现为「未登记的路径：<自己树里的路径>」。这一步不能省。
HARNESS_ROOT="${HARNESS_ROOT:-$(cd "$HARNESS_LIB_DIR/../../.." >/dev/null 2>&1 && pwd -P)}"
HARNESS_ROOT="$(canon_path "$HARNESS_ROOT")"
ROOTS_TSV="${ROOTS_TSV:-$HARNESS_ROOT/features/.harness/codegraph-roots.tsv}"
