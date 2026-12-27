# Toast / Dialog 候选评审图（非权威归档）

> 本目录保存 2026-12-27 弹窗设计讨论期间给维护者对比看过的候选视觉板与生成 HTML，**仅作决策过程与审美演进归档，不是权威设计来源**。

- 权威设计以 `docs/design/DESIGN.md`（v1.12.0「弹窗系统」节）、`docs/superpowers/specs/2026-12-27-toast-dialog-system-design.md` 和 `docs/design/prototype.html` 为准。
- 早期对比稿里的「统一深色胶囊 Toast」「浅色内嵌常驻错误条占位」「底部同槽互斥」均已被维护者后续意见取代；最终生效的是「重要 Toast 顶部悬浮、消息 Toast 底部悬浮（亮白暗深）、错误浮层不占布局、Dialog 明暗双模板」。
- 关键确认演进：
  - `preview-3-dialog-states.png`：亮色 Dialog 三模板（维护者确认「dialog没问题」）；
  - `preview-4-adaptive-toast.png` / `preview-5-dark-dialog.png`：亮白暗深 Toast 与暗色 Dialog（方向获认可，错误占位与位置随后调整）；
  - `preview-6-floating-error.png`：错误不占布局的过渡方案（随后由顶部重要 Toast 正式承接顶部重要错误）；
  - `preview-7-top-bottom-toast.png`：重要 Toast 顶部 / 消息 Toast 底部双通道（最终确认稿概念板）。
- 最终权威原型实测截图见 `docs/design/previews/toast-dialog-*.png` 与 `dialog-*.png`，验证记录见 `docs/qa/reports/2026-12-27-toast-dialog-design.md`。