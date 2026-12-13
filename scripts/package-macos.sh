#!/usr/bin/env bash
# 把编译好的可执行文件打成 `MyTools.app` 与 dmg。
#
# 用法：scripts/package-macos.sh <可执行文件> <版本号> <架构名> <图标目录> <输出目录>
#   架构名用于文件名，取 `arm64` 或 `intel`。
#
# 只在 macOS 上运行：用到 `iconutil`、`codesign` 与 `hdiutil`。
# 没有开发者证书时做临时签名（ad-hoc）：Apple 芯片上的应用至少要这样签名才能运行；
# 临时签名无法通过 Gatekeeper 的公证检查，用户首次打开要走「右键 → 打开」。
set -euo pipefail

if [[ $# -ne 5 ]]; then
  echo "用法：$0 <可执行文件> <版本号> <架构名> <图标目录> <输出目录>" >&2
  exit 2
fi

binary="$1"
version="$2"
arch="$3"
icons="$4"
out="$5"

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

[[ -f $binary ]] || { echo "找不到可执行文件：$binary" >&2; exit 1; }
[[ -d $icons/AppIcon.iconset ]] || { echo "找不到图标：$icons/AppIcon.iconset" >&2; exit 1; }

# 交叉编译时容易把架构写错，发布前核对一下，别把另一种架构的包当成本架构的。
expected="$arch"
if [[ $arch == intel ]]; then
  expected=x86_64
fi
actual=$(lipo -archs "$binary")
if [[ $actual != "$expected" ]]; then
  echo "可执行文件的架构是 $actual，与预期的 $expected 不一致" >&2
  exit 1
fi

app="$out/MyTools.app"
staging="$out/dmg"
rm -rf "$app" "$staging"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$staging"

echo "可执行文件架构：$actual"

cp "$binary" "$app/Contents/MacOS/MyTools"
chmod +x "$app/Contents/MacOS/MyTools"

iconutil -c icns "$icons/AppIcon.iconset" -o "$app/Contents/Resources/AppIcon.icns"
sed "s/@VERSION@/$version/g" "$root/packaging/Info.plist" >"$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist" >/dev/null

codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict "$app"

# dmg 里放一份「应用程序」的快捷方式，用户可以拖进去安装。
cp -R "$app" "$staging/"
ln -s /Applications "$staging/Applications"

dmg="$out/MyTools-$version-macos-$arch.dmg"
rm -f "$dmg"
hdiutil create -volname "MyTools $version" -srcfolder "$staging" -ov -format UDZO -quiet "$dmg"
rm -rf "$staging"

echo "已生成：$dmg"
