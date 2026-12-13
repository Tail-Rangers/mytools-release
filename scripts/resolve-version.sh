#!/usr/bin/env bash
# 解析这次要发布的版本号，并做一致性检查。
#
# 版本号的唯一来源是源码的 `Cargo.toml`：手动触发的输入与标签推送的标签名都只是
# 「预期」，与清单不一致时直接失败，避免打出与二进制实际版本对不上的包。
#
# 环境变量：
#   INPUT_VERSION  手动触发时填写的版本号，可为空（含或不含前缀 v 都可以）
#   REF_NAME       本次运行的引用名，标签触发时形如 `v0.1.0`
#   EVENT_NAME     触发事件名
#   GITHUB_OUTPUT  有值时把结果写进去
#   SOURCE_DIR     源码目录，默认 `source`
#
# 输出：version（0.1.0）、numeric_version（0.1.0.0）、tag（v0.1.0）、commit（源码提交）
set -euo pipefail

source_dir="${SOURCE_DIR:-source}"
manifest="$source_dir/Cargo.toml"

if [[ ! -f $manifest ]]; then
  echo "找不到源码的清单文件：$manifest" >&2
  exit 1
fi

# 只认 `[package]` 段里的 version，避免误读 `[workspace.package]` 或依赖的版本。
manifest_version=$(awk '
  /^\[/ { section = $0 }
  section == "[package]" && /^version[[:space:]]*=/ {
    value = $0
    sub(/^[^=]*=[[:space:]]*"/, "", value)
    sub(/".*$/, "", value)
    print value
    exit
  }
' "$manifest")

if [[ -z $manifest_version ]]; then
  echo "$manifest 里没有找到 [package] 的 version" >&2
  exit 1
fi

if ! [[ $manifest_version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?(\+[0-9A-Za-z.-]+)?$ ]]; then
  echo "源码里的版本号 $manifest_version 不是语义化版本" >&2
  exit 1
fi

version="${INPUT_VERSION:-}"
version="${version#v}"
version="${version:-$manifest_version}"

if [[ $version != "$manifest_version" ]]; then
  echo "指定的版本号 $version 与源码 Cargo.toml 里的 $manifest_version 不一致" >&2
  exit 1
fi

tag="v$version"

# 标签触发时，标签名就是这次发布的声明，必须与源码版本对得上。
if [[ ${EVENT_NAME:-} == push && ${REF_NAME:-} != "$tag" ]]; then
  echo "标签 ${REF_NAME:-（空）} 与源码版本 $tag 不一致" >&2
  exit 1
fi

# Windows 的版本资源要求四段纯数字，预发布标记与构建元数据只保留核心版本。
core="${version%%-*}"
core="${core%%+*}"
IFS=. read -r major minor patch <<<"$core"
numeric_version="$major.$minor.$patch.0"

commit=$(git -C "$source_dir" rev-parse HEAD)

echo "版本：$version（标签 $tag，Windows 版本资源 $numeric_version）"
echo "源码提交：$commit"

if [[ -n ${GITHUB_OUTPUT:-} ]]; then
  {
    echo "version=$version"
    echo "numeric_version=$numeric_version"
    echo "tag=$tag"
    echo "commit=$commit"
  } >>"$GITHUB_OUTPUT"
fi
