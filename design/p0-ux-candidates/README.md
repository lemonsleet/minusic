# P0 UX 批次候选评审稿（未批准，不改正式原型）

> 生成时间：2026-12-30。对应方案文档：`docs/superpowers/specs/2026-12-30-p0-ux-batch-design.md`（`status: review`）。
> 本目录仅为候选草稿与预览证据归档，**不是权威设计来源**。维护者已于 2026-12-30 确认进入编码，正式契约以 `docs/design/DESIGN.md`、`PAGES.md`、`prototype.html` 与 `docs/superpowers/specs/2026-12-30-p0-ux-batch-design.md`（含 §15 维护者最终补充）为准。
> 与候选稿不同的最终拍板：首页标题用 `Minusic` 品牌名+右上设置图标（非「所有音乐」纯标题）、歌曲列表不显示时长秒数、分段控件定 44dp、未知语言回退英文；其余按候选推荐执行。候选 HTML 保留评审时原样用于追溯。

## 文件清单

| 文件 | 用途 |
|---|---|
| `index.html` | 可直接用 Chrome / Edge 打开的单文件交互候选板（零外部依赖），内含 `?audit=1` 自动几何与文本截断审计 |
| `preview-board-zh.png` | 中文默认态整板预览图（Chrome headless 渲染，2180×1560） |
| `preview-board-en.png` | 英文默认态整板预览图（触发示例顶部通知条，2180×1560） |
| `audit-result.json` | 候选稿自动审计结果与元数据（8 组中英文/屏宽/字号矩阵、播放页 A/B 混跑，`allPass: true`） |

## 浏览器里怎么体验

打开 `index.html` 后：

1. 顶部工具栏切换 **语言（中文/English）**、**字号倍率（1.0× / 1.3× / 2.0×）**、**屏宽（360/390/411/480dp）**、**材质（标准/玻璃）**、**配色（青玉案/朱弦/杏花天/紫竹调）**，观察英文文本不省略与整页背景配色联动。
2. 卡片 1（首页）：点「模拟键盘弹出」看 Tabbar 留在屏幕底部不随键盘上弹；点「无歌单待机小唱片」看非黑色主题唱纹待机唱片；点「多选」看隐藏 Tabbar 与底部四等分深色胶囊。
3. 卡片 2（播放页）：切换候选 A（播放键留在底部原小唱片锚点线）与候选 B（控制组整体上移 32dp）；直接在播放页背景上向下拖拽可体验跟手下拉关闭与回弹；拖动唱臂松手模拟“抬臂→切下一曲→重新落针”。
4. 卡片 3（通知条）：点「弹出示例通知」体验状态栏下 **64dp** 新位置、5s 倒计时自动关闭、鼠标左右拖拽横滑关闭与点 × 关闭。
5. 卡片 4（外观）：点「主题模式」或播放体验页「语言切换」看 **40dp** 矮分段与滑块移动动画；对比配色方案甲（4×2 全名网格）与方案乙（单行 8 点+下方选中名）。
6. 卡片 5（过渡与 BottomSheet）：对比过渡方案甲（96dp 等宽横滑卡）与方案乙（3+2 两行网格）；点「打开 BottomSheet（玻璃材质下测不透）」验证无右上角叉号、底色 alpha=1.0 不透明（先把材质切到玻璃再开最能看出差异）。

## 自动审计覆盖范围

运行方式（Windows PowerShell，本机 Chrome）：

```powershell
& "C:\Program Files\Google\Chrome\Application\chrome.exe" --headless=new --disable-gpu `
  --user-data-dir="$env:TEMP\lmp-candidate-audit" --virtual-time-budget=4000 `
  --dump-dom "file:///E:/deepseek-harness/work-workspace/local-music-player/design/p0-ux-candidates/index.html?audit=1"
```

断言项：
- `.an`（配色名）、`.tl`（过渡名）、`.seg .sl`（分段标签）在 8 组矩阵下 `scrollWidth <= clientWidth + 1`（零省略、零截断）。
- 播放页 4 个无背景切歌/模式键与 56dp 播放/暂停钮垂直中心差 `|ΔY| <= 0.5px`；4 键与点赞键 `backgroundColor` 全透明。
- BottomSheet 计算底色 alpha = 1（即使在玻璃材质下），且无 `.sheet-close` 右上角叉号。
- 待机小唱片非 `rgb(16,20,24)` 黑色；顶部通知卡顶缘距状态栏底边 = `64dp`（原 `8dp` 下移一个 56dp 通知条高度）。
- 分段控件常态高度 = `40dp`；多选时 Tabbar 隐藏。
