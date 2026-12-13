# MyTools @VERSION@

本次发布的安装包由源码仓库 [Tail-Rangers/mytools](https://github.com/Tail-Rangers/mytools) 的提交 `@COMMIT@` 构建。

## 下载

| 系统 | 架构 | 文件 |
| --- | --- | --- |
| macOS | Apple 芯片（M 系列） | `MyTools-@VERSION@-macos-arm64.dmg` |
| macOS | Intel | `MyTools-@VERSION@-macos-intel.dmg` |
| Windows | 64 位 | `MyTools-@VERSION@-windows-x64-setup.exe` |
| Windows | 32 位 | `MyTools-@VERSION@-windows-x86-setup.exe` |

## 安装

### macOS

1. 打开 dmg，把 MyTools 拖进「应用程序」。
2. 应用没有开发者证书、没有公证，第一次打开会被 Gatekeeper 拦下：在访达里右键选「打开」，
   或先执行下面的命令去掉隔离标记。

   ```bash
   xattr -dr com.apple.quarantine /Applications/MyTools.app
   ```

3. 启动后不弹窗口，图标出现在菜单栏；按 `Option + Space` 唤起搜索框。退出从菜单栏图标的菜单里选。

### Windows

1. 运行 setup，装到当前用户目录，不需要管理员权限。
2. 安装后从开始菜单打开 MyTools，图标出现在通知区域，按 `Alt + Space` 唤起搜索框。
3. 插件界面依赖系统的 WebView2 运行时：Windows 11 与较新的 Windows 10 已自带，
   更早的系统需要先装
   [WebView2 运行时](https://developer.microsoft.com/microsoft-edge/webview2/)。
4. 安装包没有代码签名，首次运行可能出现 SmartScreen 提示：选「更多信息 → 仍要运行」。

## 说明

- 应用处于早期开发阶段，功能与插件 API 都可能变化。
- 应用数据保存在各平台的用户数据目录（macOS 为 `~/Library/Application Support/MyTools`，
  Windows 为 `%APPDATA%\MyTools`），卸载不会删除这些数据。
