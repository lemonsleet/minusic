---
id: DOC-ENG-RELEASE
title: 发布工程要求
status: approved
owner: 项目维护者
version: 2.0.0
updated: 2026-12-25
---

# 发布工程要求

- 签名：独立 keystore（存放在仓库外，不入库）；同包名同签名；`versionCode` 严格递增；禁止 release 回退 debug 签名（fail-closed 门禁见 `build.gradle.kts`）。
- 渠道：首版 APK 手动分发；后续可加商店。
- 更新：不强制重启；同签名递增 `versionCode` 覆盖安装（`adb install -r`）保留本地数据。
- **回滚：Android 拒绝低 `versionCode` 直接覆盖（`INSTALL_FAILED_VERSION_DOWNGRADE`），不可简单覆盖旧 APK**。须先在 App 内导出备份 → 卸载新版 → 安装旧版 → 重新扫描 → 从备份安全恢复。完整步骤与实测命令见 [RUNBOOK](../release/RUNBOOK.md)。
- 清单：第三方许可（`docs/release/LICENSES.md`）、隐私政策（`docs/release/PRIVACY.md`）、版本说明（`docs/release/notes/`）随版本同步更新。