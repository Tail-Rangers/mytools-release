#!/usr/bin/env bash
# 由模板生成发布说明，并在末尾附上文件清单与 SHA-256。
#
# 用法：scripts/make-release-notes.sh <版本号> <源码提交> [产物目录]
# 输出：<产物目录>/notes.md 与 <产物目录>/SHA256SUMS.txt
set -euo pipefail

version="$1"
commit="$2"
dist="${3:-dist}"

template="packaging/release-notes.md"
[[ -f $template ]] || { echo "找不到模板：$template" >&2; exit 1; }

shopt -s nullglob
targets=("$dist"/*.dmg "$dist"/*.exe)
if (( ${#targets[@]} == 0 )); then
  echo "$dist 里没有任何安装包，不发布" >&2
  exit 1
fi

names=()
for path in "${targets[@]}"; do
  names+=("$(basename "$path")")
done

(
  cd "$dist"
  sha256sum "${names[@]}" >SHA256SUMS.txt
)

{
  sed -e "s/@VERSION@/$version/g" -e "s/@COMMIT@/$commit/g" "$template"
  echo
  echo "## 文件"
  echo
  for path in "${targets[@]}"; do
    size=$(du -h "$path" | cut -f1 | tr -d '[:space:]')
    printf -- '- `%s`（%s）\n' "$(basename "$path")" "$size"
  done
  echo
  echo "## SHA-256"
  echo
  echo '```text'
  cat "$dist/SHA256SUMS.txt"
  echo '```'
} >"$dist/notes.md"

echo "已生成发布说明：$dist/notes.md"
cat "$dist/notes.md"
