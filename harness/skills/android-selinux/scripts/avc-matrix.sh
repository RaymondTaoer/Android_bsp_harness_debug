#!/usr/bin/env bash
# 把 logcat 文本按 scontext/tcontext/tclass/perm/permissive 归类计数。
# 用法：avc-matrix.sh [logcat文件]   # 省略则从 stdin 读
# 输出按次数降序，条目形如：
#   50 0 system_suspend -> sysfs dir { read }
set -uo pipefail
LOG="${1:--}"
if [[ "$LOG" == "-" ]]; then
  DATA="$(cat)"
else
  DATA="$(tr -d '\r' < "$LOG")"
fi
printf '%s\n' "$DATA" \
  | grep "avc: denied" \
  | grep -v "msg='avc:" \
  | sed -n 's/.*avc: denied { \([^}]*\) } .*scontext=\(u:r:[^:]*\):.*tcontext=\(u:object_r:[^:]*\):.*tclass=\([^ ]*\) permissive=\([01]\).*/\5 \2 -> \3 \4 { \1 }/p' \
  | sort | uniq -c | sort -rn
