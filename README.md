# Flutter iOS Smoke Test

这是一个最小 Flutter 应用，打开后显示 `Flutter iOS Smoke Test`。在 Linux 上开发和测试，由 GitHub Actions 构建 iOS 模拟器产物。个人 Mac 不需要安装 Flutter，也不需要配置 Apple 签名。

## Linux：本地开发和测试

安装 `.flutter-version` 中指定的 Flutter SDK。在初始化过的这台 Linux 上，可以把已安装的 SDK 加入当前终端的 `PATH`：

```bash
export PATH="$HOME/.local/share/flutter-sdks/$(< .flutter-version)/bin:$PATH"
flutter --version
flutter pub get --enforce-lockfile
flutter analyze
flutter test
```

## GitHub：构建模拟器 App

1. 将项目推送到 GitHub 仓库的**默认分支**，确保包含 `.github/workflows/ios-simulator.yml`。
2. 打开仓库的 **Actions → iOS Simulator → Run workflow**，手动触发默认分支构建。
3. 构建成功后，在运行详情的 **Artifacts** 中下载 `ios-simulator`。如果解压后得到 `ios-simulator.zip`，再解压一层获得 `Runner.app`。

工作流使用 GitHub 托管的 `macos-latest` runner，安装项目指定版本的 Flutter，并记录实际使用的 Xcode 版本。这个产物只适用于 iOS 模拟器，不是可装到真机的 IPA。

## Mac：运行构建产物

在 Xcode 27 上用 `open -a DeviceHub` 打开模拟器界面并启动一台 iPhone（Xcode 26 及更早用 `open -a Simulator`）。然后在 `Runner.app` 所在目录中运行：

```bash
xcrun simctl list devices booted
xcrun simctl install booted ./Runner.app
xcrun simctl launch booted dev.flutterdemo.flutterIosSmoke
```

如果同时启动了多台模拟器，请把 `install` 和 `launch` 命令里的 `booted` 替换为目标设备 ID。看到 `Flutter iOS Smoke Test` 就表示验证通过。
