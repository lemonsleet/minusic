---
id: DOC-PRIVACY
title: minusic 隐私政策
status: current
owner: 项目维护者
version: 2.0.0
updated: 2026-12-25
---

# minusic 隐私政策

生效版本：`0.2.0`（`versionCode` 3 起），更新日期：2026-12-25。

## 1. 核心结论：纯本地离线运行，技术上不具备联网上传能力

minusic 是离线优先的本地音乐播放器：**没有账号体系、不接广告 SDK、不接统计分析/崩溃上报 SDK、不向任何服务器上传你的曲库、标签、封面或播放记录**。

可核查的技术依据（针对发布包合并后 Manifest）：
- 发布包合并后的 `AndroidManifest.xml`（`app/build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml`）**未声明 `android.permission.INTERNET`**。在 Android 沙箱机制下，没有该权限应用进程无法建立互联网套接字连接，因此不可能把数据发到外部服务器。
- 合并后 Manifest 中存在 `ACCESS_NETWORK_STATE`：该权限由底层解码播放库 `androidx.media3:media3-common` / `media3-exoplayer`（1.4.1）自动合并引入，只能用于**读取本机网络连接状态**（如 Wi-Fi/移动网络状态判断），**不能用来传输数据**。minusic 自身代码不发起任何联网请求。

## 2. 权限与使用目的（最小权限原则）

| 权限 / 能力 | 用途 | 拒绝后的行为 |
|---|---|---|
| `READ_MEDIA_AUDIO`（Android 13+）/ `READ_EXTERNAL_STORAGE`（仅 API ≤ 32，`maxSdkVersion="32"`） | 扫描与读取本机共享媒体库中的音频文件及标签、内嵌封面 | 显示首次使用/权限引导页，仍可通过系统文件选择器（SAF）手动导入音频；离线/撤权已入库引用保留 |
| `POST_NOTIFICATIONS`（Android 13+） | 显示后台播放前台服务通知与系统媒体控制卡片 | 内嵌说明（非 Toast），音乐仍播放，媒体控制由系统会话能力决定 |
| `FOREGROUND_SERVICE`、`FOREGROUND_SERVICE_MEDIA_PLAYBACK` | 切到后台、锁屏或息屏时维持音乐播放与系统媒体会话（`mediaPlayback` 类型） | 系统正常管理后台播放服务 |
| `WAKE_LOCK` | 播放期间防止 CPU 休眠导致播放中断 | 系统正常管理电源 |
| SAF URI 临时/持久读写授权（不申请 `MANAGE_EXTERNAL_STORAGE` 全盘权限） | 仅在用户主动点击「导入音频」「导出备份」「选择备份文件」时，由系统文件选择器（DocumentsUI）授权访问用户指定的具体文件/目录 | 用户取消选择即中止操作，不修改任何数据 |

说明：合并后 Manifest 还有 `com.lemonsleet.minusic.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`，这是 AndroidX 为**本应用私有**动态广播接收器自动生成的签名级防护权限（保护应用不被外部恶意广播伪造触发），不收集任何个人数据。

## 3. 本地数据与备份

- 曲库索引、标签、收藏、歌单、手动分类、最近播放、外观设置及播放快照仅保存在设备本地 SQLite（Drift）数据库及应用私有目录中。
- 本地备份文件（`minusic-backup` v1 JSON）只包含：收藏、歌单及条目顺序（含重复项）、手动分类覆盖、最近播放记录和用户外观/设置项；**不包含音频文件、播放队列、播放快照、封面缓存、系统权限授权状态**。
- 备份文件仅通过用户主动触发写入用户选择的存储位置。安全恢复时会先在用户选定位置生成一份 `.safety.json` 当前数据备份（用于回滚与审计），再替换本地用户数据。

## 4. 数据删除与第三方许可

- 卸载应用即删除应用私有数据库中的所有本地记录；用户导出的备份文件由用户自行保留或删除，应用不会删除用户导出的文件。
- 第三方依赖许可清单见 `docs/release/LICENSES.md`，App 内「关于 → 第三方许可」页也提供 Flutter/Dart 依赖许可查看入口。