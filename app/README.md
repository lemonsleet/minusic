# minusic Flutter app

Android 本地音乐播放器正式产品工程。当前仅包含 Task 1 工程骨架，不代表权限、扫描或播放功能已经实现。

## 环境

- Flutter 3.35.7 / Dart 3.9.2
- minSdk 26，targetSdk/compileSdk 35
- Riverpod、go_router、Drift、ARB/AppLocalizations

## 常用命令

```powershell
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
dart format .
flutter analyze
flutter test
flutter build apk --debug
```

生成文件包括 Drift `*.g.dart` 和 `lib/l10n/app_localizations*.dart`，不得手工修改。架构与任务见 `../docs/arch/ARCHITECTURE.md` 和 `../docs/eng/PLAN.md`。

## 真机热重载调试

手机已安装 release 正式包时，不要直接 `flutter run`（签名冲突且可能触发卸载丢数据）。使用仓库根目录脚本以 release 同签名 debug 包 + `flutter attach` 调试，支持保存 `.dart` 自动热重载：

```powershell
powershell -ExecutionPolicy Bypass -File ..\scripts\dev_hot_reload.ps1
```

详见 [`docs/eng/DEV-HOT-RELOAD.md`](../docs/eng/DEV-HOT-RELOAD.md)。
