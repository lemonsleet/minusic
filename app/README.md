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