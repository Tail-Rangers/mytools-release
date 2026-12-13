# MyTools 发布仓库

这个仓库**不放源码**，只放打包发布用的 GitHub Actions 流程与打包脚本。每次运行时
现从 [`Tail-Rangers/mytools`](https://github.com/Tail-Rangers/mytools) 检出源码，构建
三个平台的安装包，产物发到本仓库的 [Releases](../../releases)。

## 产物

| 系统 | 架构 | 文件 |
| --- | --- | --- |
| macOS | Apple 芯片（`aarch64-apple-darwin`） | `MyTools-<版本>-macos-arm64.dmg` |
| macOS | Intel（`x86_64-apple-darwin`） | `MyTools-<版本>-macos-intel.dmg` |
| Windows | 64 位（`x86_64-pc-windows-msvc`） | `MyTools-<版本>-windows-x64-setup.exe` |
| Windows | 32 位（`i686-pc-windows-msvc`） | `MyTools-<版本>-windows-x86-setup.exe` |

另外附一份 `SHA256SUMS.txt`。macOS 的打的是 `MyTools.app`（临时签名，未公证），
Windows 的是 Inno Setup 安装程序（装到当前用户目录，不需要管理员权限）。

## 怎么发布

版本号只认源码 `Cargo.toml` 里的 `[package] version`，手动填的版本与标签名都必须与它一致，
不一致会直接失败——避免打出名字与二进制实际版本对不上的包。

### 方式一：推标签

```bash
# 源码的 Cargo.toml 里已经是 0.1.0
git tag v0.1.0
git push origin v0.1.0
```

### 方式二：手动运行

```bash
# 用源码默认分支的最新提交
gh workflow run release.yml

# 指定源码的提交或分支，并覆盖版本号（仍需与 Cargo.toml 一致）
gh workflow run release.yml -f source_ref=<提交或分支> -f version=0.1.0
```

也可以在仓库的 Actions 页面点 `打包发布` → `Run workflow`。

同一个版本重复运行会覆盖已存在的 release 中的同名文件。

## 需要配置的 secret

| 名称 | 何时需要 | 内容 |
| --- | --- | --- |
| `SOURCE_REPO_TOKEN` | 源码仓库是**私有**仓库时 | 能读取 `Tail-Rangers/mytools` 的 PAT（细粒度令牌给 Contents: Read 即可） |

源码仓库公开时不用配置：`GITHUB_TOKEN` 就能匿名检出公开仓库。

## 目录

```text
.github/workflows/release.yml   打包与发布流程
packaging/Info.plist            macOS 应用包的 Info.plist 模板（@VERSION@ 会被替换）
packaging/mytools.iss           Inno Setup 安装包脚本
packaging/release-notes.md      发布说明模板（@VERSION@、@COMMIT@ 会被替换）
scripts/resolve-version.sh      解析并校验版本号
scripts/make-icons.py           生成 .iconset 与 .ico（只用 Python 标准库）
scripts/package-macos.sh        打 .app 与 dmg
scripts/package-windows.ps1     调用 ISCC 打安装程序
scripts/make-release-notes.sh   生成发布说明与 SHA-256 清单
```

## 已知限制

- 没有代码签名与公证：macOS 首次打开要在访达里右键选「打开」，Windows 会出现 SmartScreen 提示。
  以后拿到证书时，在 `scripts/package-macos.sh` 里把 `codesign --sign -` 换成开发者证书，
  并加上 `xcrun notarytool` 的公证步骤即可。
- Windows 上 32 位（`i686-pc-windows-msvc`）这条腿目前编不过：`rquickjs-sys 0.15` 只提供了
  x86_64 等平台的 FFI 绑定，没有 32 位 MSVC 的。要出 32 位包，需要在源码 `Cargo.toml` 里加一个
  `quickjs-bindgen = ["rquickjs/bindgen"]` 特性并在构建时打开（还要在运行镜像里装 LLVM，
  bindgen 依赖 libclang）。在这之前写条腿会失败，其余架构的安装包照常发布。
- 安装程序的界面是英文：Inno Setup 6 不自带简体中文语言文件。
