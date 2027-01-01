---
id: DOC-HANDOFF
title: 项目跨会话交接
status: approved
owner: 项目维护者
version: 1.0.0
updated: 2027-01-01
supersedes: null
tags: [handoff, session, holographic-ring, open-source-plugin]
---

# 项目跨会话交接

## 1. 本次交接

- 更新时间：2027-01-01（Asia/Shanghai）
- 当前阶段：开源包 `holographic_ring 0.1.0` **已公开建仓并推送 tag `v0.1.0`**；`52d66ca` 审查后隔离包真机回归已补测通过；minusic 已切 git tag 依赖并推送分支 `feat/player-holographic-ring-pkg`。剩余冻结项为：合并 `main`、pub.dev 首发（`dart pub publish`）、正式包恢复。
- 当前基线：
  - 开源包远端：`https://github.com/lemonsleet/holographic_ring`（公开仓），**GitHub 默认分支已规范为 `main`**（维护者 2027-01-01 批准方案 A 建立，`main` 当前指向 **`b2c97358abb2f3d9b9f77cd41fa48938a8824c58`**，含 pub `meta` 依赖声明修复与测试稳定性修正；原开发分支 `feat/initial-plugin` 也仍指向 `b2c9735` 未删）；附注 tag **`v0.1.0`**（解引用指向 `52d66ca3`）未动。本地包仓在 `E:\deepseek-harness\work-workspace\holographic_ring`，本地已切到 `main` 并跟踪 `origin/main`，工作区干净，本地历史 `master`（`0defd09`）保留未推。
  - minusic worktree：`E:\deepseek-harness\work-workspace\local-music-player-hyperos-ring`，分支 **`feat/player-holographic-ring-pkg`**，已 push 至 `origin/feat/player-holographic-ring-pkg`。提交链：`21f04eb`（D7 原分支 tip）→ `315fe41`（接入实现）→ `a4cb7dd`（HANDOFF 补记）→ **`423f0fe580346d540968dd1b81e1870229baf67a`**（依赖切 git tag `v0.1.0` + 审查后真机回归证据 + 文档同步）→ 其后仅一笔补记 CI 结果的文档提交（哈希以 `git log -1` 为准）。
  - **未触碰的分支与合并状态**：`feat/player-hyperos-charging-ring` 与 `origin/feat/player-hyperos-charging-ring` 均仍为 **`21f04eb`**；`main`/`origin/main` 仍为外部会话推进的 **`9006171`**，本分支与其 merge-base 仍为 `83679d8`，**未合并 `main`**。
  - CI 状态：主提交 `423f0fe580346d540968dd1b81e1870229baf67a` 的 exact-head CI 已通过：GitHub Actions `flutter-ci` run [`53067194733`](https://github.com/lemonsleet/minusic/actions/runs/53067194733) `success`（6m46s，`validate_design.py`、git tag 远端 `flutter pub get`、`gen-l10n`、`build_runner`、`dart format --set-exit-if-changed .`、`flutter analyze`、`flutter test`、原生 `testDebugUnitTest`、`flutter build apk --debug` 全部 ✓，证明切 git tag `v0.1.0` 后远端 CI 无需两仓平级目录即可拉包）。

## 2. 权威依据

- 任务方案：[开源包施工方案 SPEC](superpowers/specs/2026-12-31-holographic-ring-open-source-package-design.md)（`SPEC-2026-12-31-HOLO-RING-OPENSOURCE-PKG`）。注意其中「不 push、不建仓、path 依赖」的实施期约束已被维护者 **2026-12-31 晚当次问答授权**覆盖（授权建仓 push 包 + tag `v0.1.0`、minusic 切 git tag `v0.1.0` 后 push 接入分支、`.ringdemo` 真机回归、正式包先不动）；SPEC 其余约束（四无两有、不合并 `main`、pub.dev 由维护者本人 OAuth 发布）继续有效。
- 实施与验证报告：[2026-12-31 实施报告](qa/reports/2026-12-31-holographic-ring-pkg.md)（最新补记见 **§11**，§0–§10 为初版时间快照）。
- 精选证据：
  - 初版证据：[2026-12-31-holographic-ring-pkg/README.md](qa/evidence/2026-12-31-holographic-ring-pkg/README.md)（审查前真机与 `52d66ca` PC 门禁）。
  - 审查后真机回归证据：[2027-01-01-hr-pkg-postfix-regression/README.md](qa/evidence/2027-01-01-hr-pkg-postfix-regression/README.md)。

## 3. 本次新增完成（2026-12-31 22:00 – 2027-01-01 09:20）

| 事项 | 实际结果 | 证据或位置 |
| --- | --- | --- |
| 开源包建仓与推送 | 公开仓 `lemonsleet/holographic_ring` 创建成功，`feat/initial-plugin`（`52d66ca`）与附注 tag `v0.1.0` 均 push 成功，`gh api` 与 `ls-remote` 核验远端 SHA 精确一致；`doc/demo.gif` tag URL 返回 200 可渲染，未改包源码 | `git ls-remote` 输出、报告 §11.2 |
| 审查后 `52d66ca` 隔离包真机回归 | 安装审查后 player profile APK（109,092,279 B，SHA-256 `05996A8E…DEDCC557`）到 `.ringdemo`；实测：① SAF 新缓存文件名 `383bdaa5bcbbaee11357e337eb762875.v1.bin`、`uriHash=b0d16b8f52fde5f9` 与推导完全一致，BPM 119.9998/conf 0.8359/500ms 间隔；② 冷分析 7.08s；③ 暖缓存 0.44s 内 touch 且 inode `105826` 与 SHA 不变（真命中）；④ `getAudioFileStat` size 失配（1,441,375→1,443,423 B）触发 miss 重分析换 inode 并更新头 sizeBytes，随后原字节恢复；⑤ 点环 `PLAYING→PAUSED→PLAYING` 双向通过、SAF 律动像素差 8.003；⑥ seek 四次全 PLAYING、位置 137614→140732ms 严格单调、无连波 | `docs/qa/evidence/2027-01-01-hr-pkg-postfix-regression/` |
| 设备清理与锁释放 | 屏幕恢复 `21/0/60000`，测试 mp3 与 MediaStore 行 `_id=1000002146` 全删（0 残留），`.ringdemo` 4 个测试缓存 `.v1.bin` 清空，核对自有 token 后释放 `.device-zeus.lock`（文件不存在） | `07_device_cleanup_and_lock_release.json` |
| minusic 依赖切 git tag `v0.1.0` 与门禁 | `app/pubspec.yaml` 切 `git url + ref: v0.1.0`，`pubspec.lock` 锁定 `resolved-ref=52d66ca3…`；format 0 changed、analyze 0 issues、全量 Flutter 测试全通过、Kotlin 测试全通过、release 权限较 D7 added=0/removed=0 无 `RECORD_AUDIO`、证书 SHA-256 与 D7 一致、`validate_design.py` PASSED；release 仅离线核验未装机 | 报告 §11.4 |
| minusic 分支推送 | 上述改动已本地 commit 并 push 至 `origin/feat/player-holographic-ring-pkg`（未合并 `main`） | git 远端分支 |

## 4. 修改文件

- `app/pubspec.yaml`、`app/pubspec.lock`：`holographic_ring` 由 `path: ../../holographic_ring` 切为 git tag `v0.1.0`（`resolved-ref` 精确为 `52d66ca3`）。minusic 不再要求两仓平级目录，`main` 合并与 CI 远端 `pub get` 障碍已消除。
- `docs/qa/evidence/2027-01-01-hr-pkg-postfix-regression/`（新增 9 份证据 + README）、`docs/qa/reports/2026-12-31-holographic-ring-pkg.md`（v1.1.0 追加 §11）、`docs/STATUS.md`、`docs/INDEX.md`、`docs/qa/evidence/MANIFEST.md`（v1.2.0）、本文件。
- 包仓代码零改动（保持已验证的精确提交 `52d66ca` 与 tag `v0.1.0`）。

## 5. 验证记录与未测边界

- 已通过（均为对应构建新鲜实跑）：见报告 §3 与 §11.4 表格；真机审查后回归见 §11.3。
- **仍未测/未执行**：
  - `dart pub publish --dry-run` 与 Google OAuth `dart pub publish` 首发 `0.1.0`（按 SPEC §12 与维护者决定由维护者本人执行）。
  - 合并 `main`（`9006171` 领先，merge-base `83679d8`，合入需解冲突并重跑全量门禁与真机回归）；pub.dev 发布后把依赖从 git tag 再切 `holographic_ring: ^0.1.0`（可选，非必须）。
  - 30 分钟带律动长时 soak、TalkBack 人工遍历、物理耳机插拔、非 Android 真机、Web 运行时行为（仅验证过编译通过，Chrome 无头 `flutter test` 在本机 iframe 停滞 exit 1）、人耳鼓点主观对齐。
  - 宿主懒加载边界实测确认：`rhythmControllerProvider` 只在首次打开播放页 `ref.watch` 时才实例化并开始离线分析（未打开过播放页时在库页点歌不预分析），属既定宿主行为。

## 6. 未完成与风险

- **正式包仍为外部 debug 覆盖状态（维护者已决定先不动）**：维护者确认 20:31/20:59 的外部安装出自其另一会话；此外在 2026-12-31 **22:14:11**（本会话持有 `.device-zeus.lock` 期间），外部 Codex 工作树 `C:\Users\cried\.codex\worktrees\c2aa\transition-trio` 的会话又对正式包执行了一次 `adb install -r`（`lastUpdateTime` 变为 `22:14:11`，`firstInstallTime` 仍为 `20:31:47`、未再清数据，`versionCode=9`、`DEBUGGABLE`）。截至 2027-01-01 08:46 清理时正式包即处于该状态（本回归全部写命令只发向 `.ringdemo`）。如需恢复正式签名 release 包，因签名不同通常需**先卸载 debug 包再安装 release**（卸载会清除 20:59 之后的数据），必须取得维护者当次单独授权并确认数据备份。
- **`.device-zeus.lock` 只约束遵守协议的会话**：上述 22:14 外部安装发生在本会话持锁期间，说明其他并行会话未必检查锁文件；未来上真机前除了查锁，还应只读核对前台 `mCurrentFocus` 并设置严格前台守卫。
- **本机 Git HTTPS 推送环境坑**：系统 schannel 过本地代理 `127.0.0.1:7897` 报 `SEC_E_NO_CREDENTIALS`，`!gh auth git-credential` 拉 `sh.exe` 报 `Win32 error 5`。本机 push 时可用单次命令参数（不改全局配置）：`git -c http.sslBackend=openssl -c credential.helper= -c "http.extraHeader=Authorization: Basic <base64(x-access-token:$(gh auth token))>" push ...`（base64 可用 Python 计算，避免命令行明文常驻）。minusic 的 `origin` 此前用默认配置也能 push，若再报 schannel 错误同样按 `openssl` 命令级覆盖处理。

## 7. 等待维护者决定

1. **pub.dev 首发**：维护者本人在 `E:\deepseek-harness\work-workspace\holographic_ring` 执行 `dart pub publish --dry-run` 检查无误后执行 `dart pub publish` 完成 Google OAuth 首发 `0.1.0`（pub.dev 发布后不可覆盖同名版本）。
2. **minusic 合并去向**：是否把 `feat/player-holographic-ring-pkg` 合回 `feat/player-hyperos-charging-ring`（现为 `21f04eb`），或直接合并 `main`（现为 `9006171`，需解冲突并全量重验）。
3. **正式包处置**：何时（或在确认外部会话停止后）授权用含律动的签名 release 包恢复正式包，以及旧曲库数据是否走备份恢复或重扫。
4. **发布后的依赖形态（可选）**：pub.dev `0.1.0` 上线后是否把 `app/pubspec.yaml` 从 git tag 切为 `holographic_ring: ^0.1.0`（git tag 本身已可用且支持 CI，不强制切换）。

## 8. 下一会话

1. 接续前只读核实：`git -C ... status --short`、`git -C ... log -1`、`git -C ... ls-remote origin`（网络用 `-c http.sslBackend=openssl`），核对 `.device-zeus.lock` 是否存在；若涉及真机，先只读 `adb shell dumpsys package com.lemonsleet.minusic` 核对正式包 `lastUpdateTime` 是否又被外部会话改动。
2. 唯一安全默认动作：**未获维护者当次新指令前不做 merge `main`、不打新 tag、不跑 `dart pub publish`、不动正式包 `com.lemonsleet.minusic`**。
3. 若获准操作真机：先创建带本会话标识与 ISO 时间的 `.device-zeus.lock`，安装只针对 `.ringdemo`（或经单独批准的正式包恢复），MIUI 安装弹窗自动点击失败立即停止询问维护者；测后清理测试文件、还原屏幕 `21/0/60000` 并核对 token 后释放锁。
4. 完成后同步：`docs/STATUS.md`、本文件（`docs/HANDOFF.md`）、`docs/INDEX.md`，新增证据登记 `docs/qa/evidence/MANIFEST.md`。

## 9. 2027-01-01 09:50 正式包恢复与包 pub dry-run 补记

- 按维护者本轮指令（「不会有人动正式包了，你就按你推荐开始吧，minusic暂时接入这个包」）已完成：
  - minusic 继续以 `holographic_ring` git tag `v0.1.0` 接入（`ref: v0.1.0` 不变），未合并 `main`。
  - 正式包 `com.lemonsleet.minusic` 已由外部 debug 包替换为官方签名 release 包（含律动集成，SHA-256 `1AF8576E…`）。卸载前已用 App 导出 JSON 备份（歌单 1 个 23 条等）并经 `run-as` 备份 sqlite；安装后授权 + 自动全库扫描 + App 内恢复备份全部完成，实测「我的」页 `歌单 1 个 · 23 首` 完整恢复、非 debug 包、权限 granted、0 FATAL/ANR、屏幕 21/0/60000、设备锁已释放。原始库 sqlite 副本、导出备份 JSON 与截图归档在 `E:\deepseek-harness\_archive\2027-01-01-formal-pre-uninstall-backup\`。
  - 包仓 `dart pub publish --dry-run` 从 exit 65（缺 `meta` 直接依赖声明）修复到干净树 **exit 0 / 0 warnings**（补 `meta: ^1.19.0`、加 pubspec 导入守卫测试、修一处并发测试顺序假设），已推送 `origin/feat/initial-plugin` 至 **`b2c97358abb2f3d9b9f77cd41fa48938a8824c58`**；tag `v0.1.0` 仍指向 `52d66ca` 未移动。
- 仅剩待维护者本人执行事项：Google OAuth `dart pub publish` 首发（若要求 pub.dev 源码与 git tag 严格对应，可先批准打一个指向 `b2c9735` 的新版本 tag 如 `v0.1.1` 并同步 `version: 0.1.1`），以及后续是否合并 `main`。
