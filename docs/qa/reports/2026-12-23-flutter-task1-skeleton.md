# Task 1 Flutter 工程骨架验证

日期：2026-12-23；分支：feat/task-1-project-skeleton。范围仅工程基础设施，不含权限、扫描、播放或产品页面。

## 验证

- RED：初始 4 组测试因 app/theme/database/localization/providers 尚不存在而按预期失败。
- Drift：`dart run build_runner build --delete-conflicting-outputs` 成功。
- 格式：`dart format --output=none --set-exit-if-changed .`，14 个文件 0 变更。
- 静态分析：`flutter analyze`，No issues found。
- 测试：7/7 通过（主题3、数据库1、本地化1、Provider生命周期1、启动Widget1）。
- Android：`flutter build apk --debug` 成功。

## Android 产物

- 路径：`app/build/app/outputs/flutter-apk/app-debug.apk`（不提交 Git）。
- 大小：152,315,706 bytes。
- SHA-256：`9491AB7D42A409757748F68674C43A1CDC046C03117A60EF97AAAB6F64FA9787`。

## 网络问题与处理

- services.gradle.org 官方 wrapper 下载阻塞；切换探针已验证的腾讯 Gradle 镜像。
- storage.googleapis.com Flutter Maven 下载 connection reset；使用 FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn 后构建通过。
- 网络镜像只影响依赖下载，不构成 Android 真机功能验证。

## 独立复核

- 无 Critical；2 项 Important：GoRouter 未 dispose、HANDOFF 状态滞后，已修复。
- CI 重新生成 Drift 后格式检查失败已改为生成后 format。
- 补 Provider 生命周期、数据库注入及 ThemeExtension copyWith/lerp 测试。

远端 CI：Actions run 51328473773 全部通过（checkout/setup-java v5、生成、格式、分析、7项测试、debug APK）。此前 runner 默认 Java 25 与 Kotlin 不兼容，已通过 setup-java 固定17修复。

未执行：真机安装、权限、扫描、播放、后台、格式、断连和覆盖升级验证。