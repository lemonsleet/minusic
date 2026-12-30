# 2026-12-30 P0 UX 批次真机验收证据

- 关联任务/规格：`SPEC-2026-12-30-P0-UX-BATCH`（`docs/superpowers/specs/2026-12-30-p0-ux-batch-design.md`），缺陷 `BUG-039` ~ `BUG-050`。
- 设备与系统：小米 12 Pro（`2201122C` / `zeus`），Android 15，1080×2400 @ 420dpi。
- 应用版本：`0.2.0+9`（`versionCode=9` / `versionName=0.2.0`），包名 `com.lemonsleet.minusic`，release 签名包经 `adb install -r` 覆盖安装（保留原数据，无系统同意弹窗拦截）。
- 采集时间：2026-12-30 15:10–16:28（Asia/Shanghai）。
- 来源与采集方式：`adb exec-out screencap -p` 屏幕帧缓冲、`adb shell uiautomator dump`（注意该设备 Flutter 3.50 语义文本在 `content-desc`，标签常为 `'文本\n文本'` 合并形式，匹配需按行全等）、PNG 像素/RGB 解码采样、`dumpsys media_session` 与 `adb logcat`。
- 汇总结果：`results.json`；QA 报告：`docs/qa/reports/2026-12-30-p0-ux-batch.md`。
- 说明：早期脚本误读 `text` 字段、PNG 路径误传字符串、以及外部「短信」应用弹窗抢前台造成的中间失败文件无验收价值，已移入归档目录（非删除）；本目录只保留有验收价值的最终证据。`10-sources-page-no-mini-disc.png` 为最终实测真实「音乐来源」页的新截图。

## 证据清单

| 文件 | 对应结果 |
|---|---|
| `01-home-minusic-brand-pinned-search.png` | DEV-01 PASS：首页 Minusic 品牌名+右上设置、无排序行/计数行/时长秒数、底栏正常 |
| `02-keyboard-tabbar-not-pushed-up.png` | DEV-02 PASS：键盘弹出 Tabbar 不随键盘上弹 |
| `03-appearance-accent-initial.png` | DEV-03 PASS：小米 12 Pro 切配色背景随配色联动 |
| `04-appearance-accent-zhuxian-bg.png` | DEV-03 PASS：小米 12 Pro 切配色背景随配色联动 |
| `05-appearance-accent-zizhu-bg.png` | DEV-03 PASS：小米 12 Pro 切配色背景随配色联动 |
| `06-en-appearance-palette-segmented.png` | DEV-04 PASS：英文 4x2 配色全名、分段 44dp、过渡横滑卡滑至 Off |
| `07-en-playback-transition-horizontal-cards.png` | DEV-04 PASS：英文 4x2 配色全名、分段 44dp、过渡横滑卡滑至 Off |
| `07b-en-transition-off-card-after-swipe.png` | DEV-04 PASS：英文 4x2 配色全名、分段 44dp、过渡横滑卡滑至 Off |
| `08-player-single-play-parallel-buttons.png` | DEV-05 PASS：播放页单颗 56dp 播放键、五键平行无背景、歌名下移、下拉与返回/下箭头关闭 |
| `09-bottom-sheet-no-x-opaque.png` | DEV-06 PASS：BottomSheet 无右上叉号且不透明 |
| `10-sources-page-no-mini-disc.png` | DEV-07 PASS：真实来源页隐藏小唱片与底部 Tab |
| `11-mini-disc-8x-pass-home.png` | DEV-08 PASS：小唱片点击可靠性与返回落点（分支 Navigator 直压栈 + 扫描路由刷新抑制修复后） |

- `12-final-head-appearance-4x2.png`：最终提交 `606c80c5` 安装包在小米 12 Pro 上的外观页 4×2 配色全名截图。
- exact-head CI：`52714375414`（success，`head_sha=606c80c56619b2ac80986c594c5188f148e5775e`）：<https://github.com/lemonsleet/minusic/actions/runs/52714375414>
- 装机最终 release APK SHA-256：`1B0FA7A50709F9DCEF36799B9F4E6848A4257DC5B565B855C5750435E68F38FE`（67932592 bytes，`adb install -r` 保留数据覆盖安装成功）。
- 纯物理点按（点击前不执行 `uiautomator dump`）：冷启动 5/5、热态 5/5 首次点小唱片即进播放页；紧邻 `uiautomator dump` 首点偶发失败为 MIUI UiAutomation 释放后吞首触的测量副作用。
