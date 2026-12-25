---
id: DOC-HANDOFF
title: 项目跨会话交接
status: current
owner: 项目维护者
version: 13.0.0
updated: 2026-12-25
supersedes: 12.x
tags: [handoff, flutter, task-7, release-candidate, device-qa, independent-review]
---

# 项目跨会话交接

## 1. 当前状态与分支拓扑（先看这里）

- **Task 7「全量验收与发布候选」已完成实现、两轮独立复核修复闭环、自动门禁与 Android 15 真机验收**，最终独立只读复核结论：**Ready to release: Yes**（无未修复 Critical/Important）。
- 分支：`feat/task-7-release-candidate`（已推送 `origin`），从 Task 6 分支链上的 `4af1e93` 切出。
  - **重要拓扑事实**：`feat/task-6-settings-backup`（`4af1e93`）**包含在** `feat/task-7-release-candidate` 历史中（可用 `git merge-base --is-ancestor origin/feat/task-6-settings-backup HEAD` 验证，返回 0）。因此 Task 6 与 Task 7 **都尚未合并进 `main`**；将来只需把 `feat/task-7-release-candidate` 合并/开 PR 到 `main` 即可连同 Task 6 一起合入，无需先单独合并 Task 6。
- Task 7 提交链：BASE `4af1e93` → `d224c0d`（发布前小修、初版签名门禁与 Task 7 计划）→ `d0a76bfce704cdac09d902e096b487540f600901`（`d0a76bf`，终审修复、版本号 Repository 分层、TrackTile 加固）→ 文档与证据收口提交（`d0a76bf` 之上的最新 `docs: ... [skip ci]` 提交，`git log -1` 即可核实）。
- **尚未做的事（等维护者决定）**：未合并 `main`、未打 tag、未对外正式分发 release APK、未在 GitHub 创建 Release。
- Drift `schemaVersion` 保持 **7**，Task 7 未改表结构或迁移。

## 2. 权威文档入口

跨会话接续先读本文件、`docs/STATUS.md`、`docs/INDEX.md`，然后按职责读：
- 产品与范围：`docs/product/PRD.md`、`REQUIREMENTS.yaml`；页面与交互：`docs/design/IMPLEMENTATION-HANDOFF.md`、`DESIGN.md`、`A11Y.md`。
- 技术与数据：`docs/arch/ARCHITECTURE.md`、`DATA.md`、`API.yaml`；仓库规范：根 `AGENTS.md`。
- **Task 7 唯一权威验证报告**：`docs/qa/reports/2026-12-25-flutter-task7-release-candidate.md`（含逐条命令/退出码、升级/降级原始输出、性能口径与第 7 节诚实未覆盖清单）。
- **证据元数据**：`docs/qa/evidence/MANIFEST.md`（13 张保留截图的生成时间、版本、SHA-256 与同时刻语义断言）。
- **构建/签名/升级/回滚操作手册**：`docs/release/RUNBOOK.md`；发布要求 `docs/eng/RELEASE.md`；隐私 `docs/release/PRIVACY.md`；许可 `docs/release/LICENSES.md`；版本说明 `docs/release/notes/0.2.0.md`。
- 历史 Task 6 安全恢复细节（单事务 `expectedCurrent` 比对、权限标记排除、一次性横幅）：`docs/HANDOFF.md` 第 13.0.0 版只概述要点，完整安全不变量见 `docs/qa/reports/2026-12-24-flutter-task6-settings-backup.md` 与 `HANDOFF` 历史版本 `12.0.0`（Git 历史可查）。

## 3. 签名、版本与发布产物（自包含）

- 包名：`com.lemonsleet.minusic`；`minSdk=26`、`targetSdk=35`、`compileSdk=35`；当前 `pubspec.yaml` 版本 `0.2.0+3`。
- Keystore：`E:\deepseek-harness\work-workspace\.tools\minusic-signing\`（**在仓库外，口令文件同目录，绝不提交到 Git**；需离线备份）。`app/android/key.properties` 引用它且被 gitignore。
- 证书公开指纹：DN `CN=minusic, OU=Mobile, O=lemonsleet, L=Shanghai, ST=Shanghai, C=CN`，证书 SHA-256 `8b819e974ba561d55423bba13ab5d3e599371303427d101c62ec2f90186939ce`。
- Release 构建门禁（`app/android/app/build.gradle.kts`）：
  - 校验 `key.properties` 存在、`storeFile`/`storePassword`/`keyAlias`/`keyPassword` 非空白、`rootProject.file(storeFile).isFile` 为真。
  - 不满足时不设 `signingConfig`（绝不回退 debug）；在 `packageRelease`、`packageReleaseBundle`、`signReleaseBundle`、`bundleRelease`、`validateSigningRelease`（若已注册）的 `doFirst` 抛 `GradleException("... Refusing debug-signed release")`。
  - `validateSigningRelease` 未注册时显式执行该任务名也会因任务不存在非零失败；`packageRelease` 已实测三种坏配置均 exit 1。
- **最终可复现签名 release 产物（本机路径，仓库外）**：

| 版本 | 文件 | 大小（bytes） | SHA-256 |
|---|---|---|---|
| `0.2.0+2`（基线测试包） | `E:\deepseek-harness\work-workspace\.tools\minusic-release-0.2.0+2.apk` | 63,483,431 | `A52BA97966BD6EC616D8ACCA5EE831E6AEB745D2667AE32A458F02B4CFA23796` |
| `0.2.0+3`（当前 RC） | `E:\deepseek-harness\work-workspace\.tools\minusic-release-0.2.0+3.apk` | 63,483,435 | `ABE43B7BF456088512719518769102CD89C09056C129FD538D13D65E667BF5B8` |

  - 构建命令：`build apk --release --build-name=0.2.0 --build-number=2` 与 `--build-number=3`（或 `pubspec.yaml` 为 `0.2.0+3` 时直接 `build apk --release` 对应 `0.2.0+3` 内容）。两包均经 `apksigner verify --print-certs` 核验证书 SHA-256 一致；`0.2.0+3` 连续两次构建哈希一致。
  - 设备当前状态：Xiaomi `ae7b51b1` 上保留安装的是最终 RC `0.2.0+3`（`versionCode=3`），已清理测试收藏/歌单并重置测试库重新扫描主人真实音乐；测试音频与 MediaStore 测试记录均已清理；`wm size/density/font_scale` 与 TalkBack 已恢复原设置。

## 4. 验证证据摘要（本会话实际执行）

- `dart format --output=none --set-exit-if-changed .`：140 文件 0 changed（exit 0）；`gen-l10n`：0；`analyze`：`No issues found!`（0）。
- Flutter 测试：**269/269 passed**（exit 0）。
- 原生：`./gradlew.bat testDebugUnitTest :app:lintDebug :app:lintRelease --rerun-tasks` → `BUILD SUCCESSFUL`（exit 0）；JUnit XML 33 项测试 0 failures / 0 errors / 0 skipped（`:app` 20 项）。
- `build apk --release`（含双版本 `--build-number`）：成功（0）；`python scripts/validate_design.py` 与 `git diff --check`：0。
- 独立复核：第 1 轮 `task7-final-review` 报 1C/2I/多 Minor → `d0a76bf` 修复；第 2 轮 `task7-review-verify` 确认全部闭环，结论 **Ready to release: Yes**（提出 `.kotlin/` gitignore 与 `rootProject.file` 两个小项也已顺手修入 `d0a76bf`）。
- 真机（Xiaomi 2201122C，Android 15，adb `ae7b51b1`）：
  - 最终可复现包实测：`0.2.0+2` 干净安装 → 关于页 `版本 0.2.0+2` → `adb install -r` 升级 `0.2.0+3` → 关于页 `版本 0.2.0+3`；再降级装 `0.2.0+2` → exit 1 `INSTALL_FAILED_VERSION_DOWNGRADE`（`versionCode` 保持 3）。
  - 升级数据保留深矩阵（同运行时代码构建 `48B08897` → `14B833F5`）：收藏 `1 首`、最近播放 `1 首`、歌单 `QA-UPG`（1 个，内含曲目）升级后全保留（`mine_v3_after_upgrade.png` + 语义断言）。
  - 权限撤权/重授：撤销 `READ_MEDIA_AUDIO` 后弹 **MIUI 权限管理器**（包 `com.lbe.security.miui`，文案 `允许“minusic”访问设备上的音乐和音频？` / `拒绝` / `始终允许`），重授后曲库与收藏/歌单/最近均保留。
  - 千级曲库（1000 合成 + 42 原有 = 1042 首）：MediaStore 1000 全部索引；App 全量哈希+标签扫描约 42.9s（带真实进度，可取消）；首帧冷启动 `TotalTime` 5 次 `[460,458,414,455,463]` ms；PSS 155.9MB；搜索 `0749` 精确命中。注：本机单次 `uiautomator dump` 均值 2,219ms，扣除快照开销粗估命中约 94–124ms，**不作为严格 SLO P95 统计证明**。
  - 矩阵：360/390/480dp × 1.0/2.0 首页/设置/备份/关于 0 溢出；恢复页 360/480 实测可达 `选择备份文件` 且 0 溢出；完整可见行 `更多歌曲操作` 按钮全部 `48.0×48.0dp`（底部露半行在 uiautomator 里显示裁剪高度属正常）；减少动态（animator scale=0）与 TalkBack 服务绑定冒烟通过且已还原系统设置。
- GitHub Actions：
  - `d224c0d` run `51705596229` success；`d0a76bf` run `51747470659` **success**（首次全绿，`gh run watch --exit-status` exit 0）；随后的纯文档收口提交按仓库惯例带 `[skip ci]`，不重复跑代码流水线。

## 5. 设备与环境实操注意事项（避免踩坑）

1. Flutter 命令直接调 SDK snapshot（避开 PowerShell 下 `flutter.bat` 卡锁）：
   `E:\deepseek-harness\work-workspace\.tools\flutter\bin\cache\dart-sdk\bin\dart.exe --packages=E:\deepseek-harness\work-workspace\.tools\flutter\packages\flutter_tools\.dart_tool\package_config.json E:\deepseek-harness\work-workspace\.tools\flutter\bin\cache\flutter_tools.snapshot <args>`。
2. MIUI USB 安装：确认弹窗点「继续安装」可能被倒计时/安全扫描拦截为 `INSTALL_FAILED_USER_RESTRICTED`。可复用 `.tools/minusic-qa/install_apk_miui.py`（单次安装最多点击 2 次、间隔 >6s）；仍失败就停止告知主人，绝不无限重试。用户规则：先尝试自己点，做不到直接停下告知，等用户回复后再装。
3. 不同签名 APK 切换（release 与 debug）：`adb install -r` 会报 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`，`flutter test integration_test` 内部会自动卸载重装 debug 包（清空数据与权限），跑完集成测试后需要重装 release 包并 `pm grant READ_MEDIA_AUDIO` / `POST_NOTIFICATIONS`。
4. 自动化 UI 点击：本机 `input swipe x y x y 150` 比单次 `input tap` 稳定；找节点务必过滤 `package == com.lemonsleet.minusic` 与 `mCurrentFocus`（设备上还装有 `com.m0probe.m0_android_probe` 探针，标签也含「歌曲」极易点错）。回到曲库根用底部左槽 `content-desc == '首页'`（x < 500）或按 Back。
5. 受保护广播：`AUDIO_BECOMING_NOISY` 不能由 `adb shell am broadcast` 模拟，不要再浪费时间跑超时断连脚本；要测断连须真插拔耳机或断蓝牙。

## 6. 未覆盖、残余风险与非阻断 Minor

详见验证报告第 7 节。要点：仅 Android 15 真机（未测 API 26–34 实体机）；TalkBack 仅冒烟未全程听读；RC 包未重插蓝牙测断连；24h 浸泡、万首曲库、Systrace 帧级 P95 未测；截图由同时刻 `uiautomator` 文本断言核验但模型未做像素级视觉查看。
非阻断 Minor（已记录，后续可选优化）：`favoriteAddedAt` 读取与取消非单事务（有 `_busy`/`_favoritePending` 与 `insertOrIgnore` 保护）；歌单重名查重为应用事务级无 DB 唯一索引（为保 schemaVersion 7 不改表）；`sort_sheet` 再点已选项不关面板（标准 RadioGroup 行为）；`addToPlaylist` 与在途收藏 `undo` 并发时提示文案可能覆盖（数据不受影响）。

## 7. 下一步唯一动作（维护者决定）

1. **等待维护者明确批准**后才执行合并到 `main` / 打 tag / 创建 GitHub Release 或对外分发。
2. 若维护者批准合并：建议把 `feat/task-7-release-candidate` 以 PR 或 merge 合入 `main`（自动带入 Task 6 与 Task 7）；合并前确认最新 CI 全绿。
3. 若维护者要求补充人工验收：优先真机重插蓝牙耳机确认 RC 包断连暂停，或做一次 TalkBack 听读巡检；完成后更新验证报告第 7 节即可。
4. 调试脚本与原始 JSON 结果保留在仓库外 `.tools/minusic-qa/`；若主人要求彻底清理 `.tools/minusic-qa/`，请按安全规范先列出绝对路径清单并取得确认。