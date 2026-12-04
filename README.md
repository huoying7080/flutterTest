# Headscale Connect

这是一个 iOS 用的 Headscale 客户端。它使用 `libtailscale` 把 **App 本身**作为一个节点加入自建 Headscale，不创建 iOS 系统 VPN，不会代理 Safari 等其他 App 的流量。

## 验证连接

1. 在 Headscale 服务器上为测试用户创建短期预授权密钥。不要把它提交到 Git、放在 CI 中或发到聊天。
2. 在 App 填入 Headscale 的 **HTTPS 根地址**（例如 `https://headscale.example.com`，可带端口）、节点名称和密钥，然后点 **连接**。
3. 显示 **已连接** 和分配到的 **Tailnet IP** 才算加入成功。
4. 点 **断开**，再用相同地址和节点名连接，密钥可留空。App 使用私有目录保留节点身份，不保存你输入的预授权密钥。如节点被删除或已失效，需输入新密钥。iOS 挂起 App 时，不能保证连接持续。

首版只包含连接、断开和重连，尚未包含在线/离线设备列表。

## Linux：本地开发和测试

使用 `.flutter-version` 中指定的 Flutter SDK。已安装 SDK 的这台 Linux 可以运行：

```bash
export PATH="$HOME/.local/share/flutter-sdks/$(< .flutter-version)/bin:$PATH"
flutter pub get --enforce-lockfile
flutter analyze
flutter test
```

`libtailscale` 在构建时下载并校验对应架构的原生库；Linux 需要 glibc 2.39 或更新版。

## GitHub：构建模拟器 App

1. 在 GitHub 仓库打开 **Actions → iOS Simulator → Run workflow**，选择包含这次代码的分支。
2. 构建成功后，在运行详情的 **Artifacts** 中下载 `ios-simulator`。如果解压后得到 `ios-simulator.zip`，再解压一层获得 `Runner.app`。

工作流在 GitHub 的 `macos-latest` runner 上构建。这个产物只适用于 iOS 模拟器，不是可装到真机的 IPA。

## Mac：运行构建产物

无需安装 Flutter。在 Xcode 27 上用 `open -a DeviceHub` 打开模拟器界面并启动一台 iPhone（Xcode 26 及更早用 `open -a Simulator`）。在 `Runner.app` 所在目录中运行：

```bash
xcrun simctl list devices booted
xcrun simctl install booted ./Runner.app
xcrun simctl launch booted dev.flutterdemo.flutterIosSmoke
```

有多台已启动的模拟器时，把 `booted` 换成目标设备 ID。启动后按上面的连接步骤验证。如果 Headscale 位于局域网且 iOS 提示本地网络访问，用于测试的模拟器需能访问服务器并信任其 HTTPS 证书。
