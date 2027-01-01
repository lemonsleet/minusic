# Android 真机热重载调试指南

在小米真机（已安装 release 正式包）上直接跑 `flutter run` 会因为 debug 签名与正式包冲突而失败；Flutter 在覆盖安装失败后可能尝试**卸载重装**，导致曲库/歌单/收藏等应用数据丢失。

本项目提供 `scripts/dev_hot_reload.ps1`，用 **release 同签名 debug 包 + `flutter attach` + 保存自动热重载** 的方式调试，避免卸载旧包。

## 快速使用

前置条件：USB 连接手机并开启 USB 调试（已 `adb devices` 可见），`app/android/key.properties` 已配置正式签名（与 release 发布签名一致）。

在 PowerShell 中执行（默认只在 `-File` 运行时绕过执行策略，不修改系统策略）：

```powershell
powershell -ExecutionPolicy Bypass -File E:\deepseek-harness\work-workspace\local-music-player\scripts\dev_hot_reload.ps1
```

多台设备在线时加 `-DeviceId`：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\dev_hot_reload.ps1 -DeviceId ae7b51b1
```

## 调试操作

脚本启动后（终端窗口需保持前台焦点以接收单键输入）：

| 操作 | 效果 |
| --- | --- |
| 保存 `app/lib/**/*.dart`（不含 `.g.dart` / `.freezed.dart`） | 防抖 600ms 后自动发送一次 `r` 热重载（实测约 1.2–1.6s） |
| `r` | 手动热重载 |
| `R` | 热重启（重置应用内存状态，不重新安装 APK） |
| `h` / `P` / `c` / `i` 等 | 直接透传给 Flutter 自身的按键命令 |
| `d` | 断开调试并退出脚本，**手机上的 App 继续运行** |
| `q` | 断开调试并停止手机上的 App |

其他参数：

- `-NoWatch`：关闭文件保存自动热重载，只保留手动按键 `r`/`R`。
- `-DebugSigning`：改用默认 debug 签名（仅当手机上没有安装同包名 release 包时使用；若覆盖正式包失败，脚本**不会**自动卸载，而是直接报错退出以保护数据）。

## 实现原理与脚本行为

1. 自动定位项目工具链：Flutter 3.50.4（`work-workspace/.tools/flutter-3.50.4`，以 snapshot 方式调用 `dart`）、JDK 21（设置 `JAVA_HOME`）、`GRADLE_USER_HOME` 和 Android SDK `adb`。
2. 构建 debug APK 时传入 `-Pminusic.debugReleaseSigning=true`：`app/android/app/build.gradle.kts` 仅在显式传入该参数时把 `debug` buildType 的 `signingConfig` 设为 `release`（release 签名缺失时直接 fail-fast；正式 release 构建的签名检查完全不变）。
3. 对比设备已安装包与新 APK 的签名证书 SHA-256 与 `versionCode`：一致则**跳过预装**；不一致才执行 `adb install -r -t` 覆盖安装（自动处理 `VERSION_DOWNGRADE` 加 `-d`，并在后台检测 MIUI「继续安装」弹窗尝试点击确认）。
4. 启动 App 后运行 `flutter attach -d <DeviceId> --app-id com.lemonsleet.minusic -t lib/main.dart --no-dds`，用文件监听器监听 `app/lib` 的 `.dart` 变更并通过标准输入转发按键。控制台会临时关闭行缓冲与回显以实现单键透传，退出时自动恢复原控制台模式。

## 热重载边界（Flutter 机制限制）

以下改动热重载不会生效，需 `d` 退出脚本后**重新运行脚本**（重新构建并覆盖安装 APK，数据仍保留）：

- 修改 Kotlin/Java 原生代码、`AndroidManifest.xml`、Gradle 配置或新增/升级 `pubspec.yaml` 依赖。
- 新增资源文件（图片、字体等 `pubspec.yaml` 新声明的 asset）；修改已打包 asset 内容需按 `R` 热重启或重装才稳妥。
- `main()` 或全局单例初始化逻辑改动：用 `R` 热重启才能重新执行。
- 热重载后若提示 widget 树与本地状态不一致，按 `R` 热重启即可，无需重装 APK。

> 备注：Windows PowerShell 5.1 要求含中文的 `.ps1` 以 **UTF-8 with BOM** 保存；修改 `scripts/dev_hot_reload.ps1` 后请保留 BOM。
