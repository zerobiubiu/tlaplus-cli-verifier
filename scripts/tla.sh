#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
JAR="$SKILL_DIR/tools/tla2tools.jar"

fail() {
  printf 'tla-cli: %s\n' "$*" >&2
  exit 2
}

require_java() {
  command -v java >/dev/null 2>&1 || fail "未找到 java，请先安装 JDK/JRE 11+ 并加入 PATH"
  [[ -f "$JAR" ]] || fail "缺少内置工具: $JAR"
}

usage() {
  cat <<'USAGE'
用法:
  tla.sh check <Spec.tla> [TLC参数...]
  tla.sh parse <Spec.tla> [SANY参数...]
  tla.sh simulate <Spec.tla> [TLC参数...]
  tla.sh pcal <Spec.tla> [PlusCal参数...]
  tla.sh tlc-help
  tla.sh sany-help
  tla.sh java-version

说明:
  check     使用内置 tla2tools.jar 运行官方 TLC 模型检查器
  parse     使用同一 JAR 中的 SANY 做解析/语义检查
  simulate  使用 TLC -simulate 做随机模拟；不能替代穷尽模型检查
  pcal      调用 PlusCal -> TLA+ translator

示例:
  ./scripts/tla.sh check examples/SimpleWorkflow.tla
  ./scripts/tla.sh check Model.tla -workers auto
  ./scripts/tla.sh parse Model.tla
USAGE
}

resolve_spec() {
  local input="$1"
  [[ -f "$input" ]] || fail "找不到规格文件: $input"
  local dir base
  dir="$(cd -- "$(dirname -- "$input")" && pwd)"
  base="$(basename -- "$input")"
  printf '%s\n%s\n' "$dir" "$base"
}

require_java
cmd="${1:-help}"
[[ $# -gt 0 ]] && shift || true

case "$cmd" in
  check)
    [[ $# -ge 1 ]] || fail "check 需要 <Spec.tla>"
    spec="$1"; shift
    mapfile -t parts < <(resolve_spec "$spec")
    cd "${parts[0]}"
    exec java -XX:+UseParallelGC -jar "$JAR" "$@" "${parts[1]}"
    ;;
  parse)
    [[ $# -ge 1 ]] || fail "parse 需要 <Spec.tla>"
    spec="$1"; shift
    mapfile -t parts < <(resolve_spec "$spec")
    cd "${parts[0]}"
    exec java -cp "$JAR" tla2sany.SANY "$@" "${parts[1]}"
    ;;
  simulate)
    [[ $# -ge 1 ]] || fail "simulate 需要 <Spec.tla>"
    spec="$1"; shift
    mapfile -t parts < <(resolve_spec "$spec")
    cd "${parts[0]}"
    exec java -XX:+UseParallelGC -jar "$JAR" "$@" -simulate "${parts[1]}"
    ;;
  pcal)
    [[ $# -ge 1 ]] || fail "pcal 需要 <Spec.tla>"
    spec="$1"; shift
    mapfile -t parts < <(resolve_spec "$spec")
    cd "${parts[0]}"
    exec java -cp "$JAR" pcal.trans "$@" "${parts[1]}"
    ;;
  tlc-help)
    exec java -jar "$JAR" -help
    ;;
  sany-help)
    exec java -cp "$JAR" tla2sany.SANY -help
    ;;
  java-version)
    exec java -version
    ;;
  help|-h|--help)
    usage
    ;;
  *)
    usage >&2
    fail "未知命令: $cmd"
    ;;
esac
