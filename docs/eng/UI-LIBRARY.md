---
id: DOC-ENG-UI-LIBRARY
title: 项目 UI 库
status: approved
owner: 项目维护者
updated: 2027-01-02
tags: [ui-library, design-system, flutter]
---

# 项目 UI 库（`app/lib/ui/`）

项目内自建 UI 组件库。**后续新增/改动的可见 UI 必须优先使用本库组件，禁止裸用 Material 默认视觉与 `Icons.*`。**

## 库结构

```
app/lib/ui/
├── tokens.dart      # 语义 token 桥接（间距/圆角/动效/颜色/字体）
├── icons.dart       # MinusicIcons 自绘矢量图标集（CustomPainter + SVG Path）
├── buttons.dart     # UiButton / UiIconButton / UiPressable
├── controls.dart    # UiSwitch / UiSlider / UiSegmentedCapsule / UiTextField
├── surfaces.dart    # UiCard / UiListRow / UiDialog / UiSheet / UiIconBadge
├── feedback.dart    # UiToastHost / UiToastCard / UiInlineFeedback
└── ui.dart          # 统一导出 barrel
```

导入方式：`import 'package:minusic/ui/ui.dart';`

## Tokens 映射

`tokens.dart` 将 `docs/design/tokens.json` / `tokens.css` 的值映射为 Dart 常量，颜色通过 `AppColors` / `appColorsOf(context)` / `AppMaterialStyle` 语义扩展解析。

| Token 类别 | 常量 | 来源 |
| --- | --- | --- |
| 间距 | `UiTokens.space1..space8` (4/8/12/16/24/32dp) | `tokens.json spacing` |
| 圆角 | `UiTokens.radiusCard/Dialog/Toast/Sheet/Input/Row/...` | `tokens.json radius` |
| 触控 | `UiTokens.touchMin` (48dp) | DESIGN.md §4 |
| 按钮 | `UiTokens.buttonStandardHeight` (42) / `buttonCompactHeight` (38) / `buttonTextHeight` (40) / `buttonIconVisualSize` (40) / `buttonPlayAllWidth` (132) / `buttonGroupSpacing` (12) / `buttonMinSpacing` (8) / `focusRingWidth` (2) / `focusRingOffset` (2) | [按钮系统](../design/button-system.md) |
| 动效 | `UiTokens.short/medium/toast/sheet/reduced` | MOTION.md 140–180ms |
| 颜色 | `UiColors.of(context)` → `AppColors` | `app_theme.dart` |
| 字体 | `UiTypography.h1/h2/title/body/secondary/label` | `tokens.json font.style` |

**库组件不留硬编码色值**——所有颜色来自 `AppColors` 语义 token。

## 组件 API

### MinusicIcon / MinusicIcons

自绘矢量图标（24×24 viewBox、1.5dp round stroke），替代 `Icons.*` / `CupertinoIcons.*`。

```dart
MinusicIcon(MinusicIcons.play, size: 24)
MinusicIcon(MinusicIcons.heart, color: colors.accentFg, semanticLabel: '收藏')
```

核心图标：`play` `pause` `skipBack` `skipForward` `list` `repeat` `repeat1` `shuffle` `heart` `search` `settings` `disc` `back` `plus` `check` `close` `more` `edit` `trash` `volume` `lyrics` `wave` `appearance` `share` 等 49 个。

实填变体：`playFilled` `heartFilled` `pauseFilled`。

### UiButton

全应用普通按钮统一遵循 [按钮系统](../design/button-system.md)：全圆角胶囊（`StadiumBorder`）、无投影无渐变无常驻描边；标准视觉高 **42dp**（15sp/22/600、水平内边距 20），紧凑视觉高 **38dp**（14sp/20/600、内边距 16），文字按钮视觉高 **40dp**（14sp/20/600、内边距 8，忽略 `size`）；所有类型外层最小触控热区 **48×48dp**。

```dart
UiButton(
  label: '保存',
  icon: MinusicIcons.check,          // 可选
  variant: UiButtonVariant.primary,  // primary / secondary / text / icon
  size: UiButtonSize.standard,       // standard (42dp) / compact (38dp)
  onPressed: () {},
  danger: false,                     // true 时实底 danger（覆盖 variant 底色）
  selected: false,                   // true 时透明底切为 accentSoft 浅底
  expanded: false,                   // true 时铺满可用宽度，图文整体居中
  playAll: false,                    // 「播放全部」契约：默认 132×38 视觉、132×48 热区
)
```

- 角色配色：亮色主底 `accent`（`UiColors.accentButtonFill`）、暗色主底 `accentFg`，实底前景固定配对不随对比度摇摆（`UiColors.onAccentButton` / `UiColors.onDanger`：亮色统一 `#FFFFFF`，暗色统一 `#12181C`）；次按钮 `accentSoft` 浅底无描边 + `accentFg` 字，文字/`icon` variant 常态透明 + `accentFg`（按压叠浅底）。
- 大字适配：文案可换行增高、禁止省略号/缩字；`2.0×` 字号下成组按钮应纵排等宽、主操作在下（`AppDialog`/`UiDialog` 已内置槽宽 <96dp、`textScale >= 1.8` 或文案超宽时自动纵排）。
- 交互与无障碍：`UiPressable` 内置 90ms 按压叠色（减少动态立即切换，无缩放）、`Semantics(button)` 单次朗读标签、`Tab` 遍历与 `Enter`/`Space` 激活、`2dp` 线宽 + `2dp` 外偏移的焦点环（`autofocus`/`focusNode` 可配）。
- 禁用（`onPressed: null`）：非文字类为中性浅底 `disabledSurface` + `muted` 字，文字/图标类为透明底 + `muted` 字；不可聚焦、不触发点击或触感。
- `UiButton` 不提供 `fillColor`，实底按钮前景忽略 `foregroundColor`（`UiIconButton` `filled: true` 同理忽略 `color`），保证同主题所有实底按钮文字颜色一致；`foregroundColor` 仅供固定深色沉浸页上的文字按钮指定 `immersiveCurrentTitle`（`#5FC9B8`），确保合成对比 ≥4.5:1。

### UiIconButton

```dart
UiIconButton(
  icon: MinusicIcons.heart,
  semanticLabel: '收藏',  // 必填，作为唯一读屏标签
  onPressed: () {},
  iconSize: 20,           // 视觉图形默认 20dp（页头可 24）
  size: 48,               // 最小触控边长，强制 ≥48dp
  filled: false,          // true 时实底圆（danger/主色）
  selected: false,        // true 时 accentSoft 圆形底 + accentFg 图标
  danger: false,
  color: null,            // 可选自定义常态图标色（如沉浸深色页）
)
```

固定 **40×40dp** 圆形视觉置于 **≥48×48dp** 触控热区中央，常态透明无边框；带圆形 `2dp/2dp` 焦点环、`tooltip` 可选。禁用（`onPressed: null`）为透明底 + 65% `muted` 图标色，不可点击。

### UiSwitch

```dart
UiSwitch(
  value: true,
  onChanged: (v) {},
  semanticLabel: '自动播放',
)
```

46×28dp 视觉，48dp 触控热区；`Semantics(toggled:)` 开关语义。

### UiSlider

```dart
UiSlider(
  value: 3.0,
  min: 0.5,
  max: 10.0,
  step: 0.5,
  onChanged: (v) {},
  formatValue: (v) => '${v.toStringAsFixed(1)}s',
  semanticLabel: '交叠时长',
)
```

5dp 轨道 + 18dp 拇指 + 48dp 触控；步进吸附；数值标签。

### UiSegmentedCapsule

```dart
UiSegmentedCapsule<String>(
  value: 'light',
  segments: [
    UiSegment(value: 'system', label: '跟随系统'),
    UiSegment(value: 'light', label: '浅色'),
    UiSegment(value: 'dark', label: '深色'),
  ],
  onChanged: (v) {},
)
```

选中段 accent 实底 + on-accent 前景；未选中透明底。

### UiTextField

```dart
UiTextField(
  hint: '搜索歌曲',
  leading: MinusicIcons.search,
  obscure: false,
  onChanged: (v) {},
)
```

支持 hint / obscure（含可见性切换）/ leading / trailing / error / helper。

### UiCard

```dart
UiCard(
  padding: EdgeInsets.all(16),
  selected: false,
  onTap: () {},
  child: ...,
)
```

遵循 `AppMaterialStyle`（flat / neumorphic / glass）；selected 显示 accent 描边。

### UiListRow

```dart
UiListRow(
  title: Text('歌曲名'),
  subtitle: Text('歌手'),
  leading: UiIconBadge(icon: MinusicIcons.heart),
  trailing: UiIconButton(...),
  selected: false,
  showSelectedCheck: false,
  onTap: () {},
  onLongPress: () {},
)
```

替代 `ListTile`；min 56dp 触控（48 dense）。

### UiDialog / showUiDialog

```dart
showUiDialog(
  context: context,
  builder: (_) => UiDialog(
    title: Text('确认删除'),
    content: Text('确定要删除这首歌吗？'),
    actions: [
      UiDialogAction(label: '取消', autofocus: true, onPressed: () {}),
      UiDialogAction(label: '删除', danger: true, onPressed: () {}),
    ],
  ),
);
```

替代 `AlertDialog`；160ms fade + 4dp rise（reduced-motion 100ms 纯 fade）。

### UiSheet / showUiSheet

```dart
showUiSheet(
  context: context,
  builder: (_) => UiSheet(
    title: Text('当前播放列表'),
    child: ...,
  ),
);
```

替代 `showModalBottomSheet` 默认视觉。面板底色使用 `colors.opaqueSurface`（alpha=1 强制不透明，玻璃材质下也不透底），无右上角关闭叉号。

### UiToastHost / UiToast

```dart
// 在 MaterialApp.builder 挂载一次：
final toastKey = GlobalKey<UiToastHostState>();
MaterialApp(builder: (c, child) => UiToastHost(key: toastKey, child: child));

// 底部消息 Toast：
toastKey.currentState!.show(UiToast(message: '已加入队列'));

// 顶部重要 Toast：
toastKey.currentState!.show(UiToast(
  message: '解码失败',
  tone: UiToastTone.important,
));
```

替代 `SnackBar`；底部 3s 自动消失（带动作 4.5s）与左右横滑关闭；顶部重要卡 5s 自动关闭（带动作 6s，悬停/按住暂停）并支持左右横滑与点 × 关闭，顶部偏移 `viewPadding.top + 64dp`；底部与顶部槽位独立。

### UiInlineFeedback

```dart
UiInlineFeedback(
  text: '扫描完成',
  tone: UiInlineTone.success,  // success / warning / info
  actionLabel: '查看',
  onAction: () {},
)
```

页面内嵌反馈条；替代内嵌错误横幅。

## 动效与触感继承（2026-12-30）

- `UiButton` / `UiIconButton` / `UiCard` / `UiListRow` / `UiSwitch` / `UiSlider` / `UiSegmentedCapsule` 的按压、切换、步进吸附等交互自带对应动效与 `AppHaptics` 触感（按 `MOTION.md` 触感表），新页面使用库组件即自动获得，不在页面内重复手写。
- 新页面/新路由必须经 `core/router/` 统一转场工厂注册（一级 Tab 横向滑动、二级/三级页面层叠），不允许页面内自建 `MaterialPageRoute` 或裸 `FadeTransition` 代替。
- 业务触发点（播放/暂停、切歌、收藏、模式切换、加入歌单、删除确认）统一调用 `AppHaptics`，禁止裸调 `HapticFeedback`。

## 2026-12-30 更新约定

- `UiIconButton` 增加 `plain: true`（静止态全透明无圆框描边，选中仅改图标色），默认 `iconSize` 20dp。图标尺寸统一：`iconSizeXs` 16、`iconSizeSm` 18、`iconSizeMd` 20、`iconSizeTransport` 22、`iconSizeLg`/`iconSizeNav` 24。
- `MinusicIcons` 已并入 Lucide 官方 24×24 路径（ISC 许可，见 `docs/release/LICENSES.md`）；全项目 `app/lib` 禁止出现 Material `Icons.*`（有源码守卫测试）。
- `SettingsSegmented` 总高 `UiTokens.segmentedHeight = 44dp`，单颗 `AnimatedAlign` 滑块 180ms 平移。

## 迁移规则

1. **后续新增/改动的可见 UI 必须优先使用本库组件，禁止裸用 Material 默认视觉与 `Icons.*`。**
2. 禁止引入 `AlertDialog`、`showModalBottomSheet`（裸用）、`SnackBar`、`ListTile`、`Icons.*`、`CupertinoIcons.*`。
3. `MaterialApp`、`Scaffold`、`Theme`、`ListView.builder` 等平台底座照常使用。
4. 颜色一律通过 `AppColors` / `UiColors.of(context)` 获取，禁止硬编码 `Color(0x...)`。

## 与 `shared/widgets` 的关系

`shared/widgets/` 是早期的共享组件实现，`lib/ui/` 是正式的组件库。两者功能有重叠（如 `AppListRow` ↔ `UiListRow`、`AppDialog` ↔ `UiDialog`），但 `lib/ui/` 更完整（有独立的 icons、tokens、controls），且不依赖 `Icons.*`。

### 增量迁移策略

1. **新页面/新功能**：直接使用 `lib/ui/` 组件。
2. **改动旧页面**：碰到 `Icons.*` 或裸 Material 组件时替换为 `lib/ui/` 等价物。
3. **不主动全量重写**：本轮不要求全项目迁完；由 lead 在集成阶段安排增量替换。
4. **测试保障**：`app/test/ui/` 中的 no-Icons 检查确保库内不引入 `Icons.*`。

## 如何扩展图标

1. 在 `MinusicIcons` 中添加新的 `MinusicIconData` 常量：

```dart
static const myIcon = MinusicIconData(
  'myIcon',
  'M12 2L2 7v10l10 5 10-5V7L12 2Z',  // SVG path on 24×24 viewBox
);
```

2. 加入 `MinusicIcons.all` 列表。
3. 图标路径遵循 Lucide 风格：24×24 viewBox、1.5dp stroke、round cap/join。
4. 实填变体加 `filled: true` 并使用封闭的填充路径。

## 测试

```bash
flutter test --no-pub test/ui
```

覆盖：渲染、主题、禁用态、回调、语义标签、no-Icons 守卫、token 值断言。
