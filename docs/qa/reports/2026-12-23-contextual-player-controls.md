---
id: QA-CONTEXTUAL-PLAYER-CONTROLS
title: 上下文底部控制与无 Toast 播放页验证
date: 2026-12-23
scope: design-prototype
---

# 上下文底部控制与无 Toast 播放页验证

> 范围：文档契约、HTML 原型、DOM 行为与截图。未执行 Flutter / Android 真机验证。

## 1. 自动检查

- RED：旧契约触发 17 项预期失败（详情页槽位、Snackbar/±10 秒、24s 旋转、新原型 DOM 等）。
- 修正否定句误伤与字面量匹配后，`python scripts/validate_design.py` 输出 `DESIGN VALIDATION PASSED`（exit 0）。

## 2. DOM 与交互

| 检查 | 实测结果 | 判定 |
| --- | --- | --- |
| 首页槽位 | 音乐 / 唱片入口 / 我的，图标在上文字在下（flexDirection=column） | 通过 |
| 详情页槽位 | 首页 / 播放暂停 / 空槽；点击中央按钮直接切换 playing 且不跳页 | 通过 |
| 播放页槽位 | 上一首 / 播放暂停 / 下一首，原位替换，锚点 cx=195、gap=27 不变 | 通过 |
| 持续旋转 | disc-cover img 24s 匀速；播放页封面 20% 透明可见、图标正向 | 通过 |
| 减少动态 | reduced 时旋转 animation-name=none | 通过 |
| 播放页工具行 | 左侧 shuffle/repeat，右侧 favorite/player-more；无旧 controls/seek-alt | 通过 |
| 进度位置 | progress.top=718 < disc.top=944（在播放按钮上方） | 通过 |
| 更多菜单 | 仅含加入歌单、歌曲信息；无 Toast DOM | 通过 |
| 收藏撤销 | 收藏→撤销后 aria-pressed true→false，状态真实回退 | 通过 |
| 内嵌反馈 | 收藏/撤销/切歌提示显示在 playerFeedback 内，无 .snackbar | 通过 |
| 360dp/2× | phone 无横向溢出；工具按钮均 48×48px | 通过 |

## 3. 预览

- `docs/design/previews/library.jpg`、`player.jpg`（整页）。
- 手机特写：`.superpowers/sdd/2026-12-23-contextual-player-controls/crop-{library,player}.png`。

## 4. 边界

- 原型为设计演示；歌曲切换仅显示内嵌提示，不执行真实音频。完整视觉定稿与 Flutter 开工仍待维护者审批。