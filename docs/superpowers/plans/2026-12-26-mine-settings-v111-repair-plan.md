# v1.11.0「我的 + 设置」修复与补齐模块方案

> 文档编号：PLAN-MINE-SETTINGS-V111-REPAIR；日期：2026-12-26；分支：`design/mine-settings-v111`。
> 依据：维护者于 2026-12-26 对本分支代码/文档审查结果指示「开始修吧」。视觉与产品契约以 `docs/design/IMPLEMENTATION-HANDOFF.md`、`docs/design/DESIGN.md`、`docs/design/PAGES.md`、`docs/product/PRD.md` 为准；本方案补充上述文档未明确的实现口径与本次修复边界。

## 1. 本次修复范围与目标

1. 消除阻断项：`JustAudioPlayer.dispose` 误调 `_cancelFade()` 导致的编译失败；`watchTagGenres` 复合查询 `ORDER BY LOWER(name)` 导致的 SQLite 运行期异常；本地化生成文件手写与官方 `gen-l10n` 输出不一致的问题。
2. 消除播放安全漏洞：暂停淡出途中关闭淡入淡出开关后音乐不停；快速播放/暂停跨 await 竞态导致旧播放意图推翻新暂停；耳机断连/音频焦点丢失走长淡出违反防外放。
3. 补齐已批准视觉契约中属于本模块的部分：流派原始标签聚合与只读详情引导；专辑页与流派页公共卡片组件、同尺寸骨架、虚拟化、2.0× 大字适配；专辑沉浸详情（REQ-014）；设置「关于」原地展开、滑杆乐观更新与事务落库；主题材质（默认/拟态/玻璃）真实作用于共享卡片并分离 `accent`/`accentFg`/`accentSoft`；跟随壁纸对比度归一与青瓷回退一致性；详情移除排序入口与全局撤销横幅；深色反馈横幅对比度修复。
4. 文档同步：`REQUIREMENTS.yaml` 重复键清理并纳入脚本校验；`AGENTS.md` 过时范围禁令同步；`FUTURE-PAGES.md`、`CHANGES.md`、`ARCHITECTURE.md`、`INDEX.md`、`STATUS.md`、`HANDOFF.md`、`CHANGELOG.md` 与实际代码、实测验证结果保持一致。

## 2. 关键口径决策（对规格歧义的明确约定）

1. **流派 = 文件原始标签**：聚合与详情过滤均基于 `track_genre_tags.raw_tag_value` 去首尾空白后的原文（精确字符串，不做大小写/连字符归并，不取预设分类名），与「分类」页的预置别名映射完全分离。`TagGenreSummary.id` 对具名流派取 `'raw:' + 原始标签`、对未标注取 `'untagged'`，避免哨兵冲突；`TrackQuery.tagGenreRawTag` 与 `TrackListParams.tagGenreRawTag` 传原始标签字符串。未标注桶条件为「该曲没有任何非空 trim 原始标签」。
2. **四宫格槽位**：取该桶前 4 首不同 `trackId` 按序各占 1 格（`artworkRefs` 为 `List<String?>`，长度 0..4），封面为 null 或加载失败时对应格画浅底音符图标，不前移、不按封面路径去重。
3. **专辑身份与 trim**：按去除空格、Tab、CR、LF 后的专辑名称聚合（SQLite `TRIM(IFNULL(album_name,''), ' '||char(9)||char(10)||char(13))`），空串为未知专辑并置后；桶计数与详情查询共用同一表达式保证一致。路由沿用现有 `StatefulShellRoute` 分支前缀（`/mine/...`、`/library/...`）以保留分支状态与原路返回（与现有 `/genres`、`/artists` 分支路径惯例一致，`PAGES.md` 顶层路径为简写），专辑参数用编码后的专辑名，未知专辑路由改为独立固定段 `albums/unknown` 或显式参数，不再使用含 NUL 的魔法字符串（落地路由为未知专辑固定段 `albums/unknown` 与具名专辑 `albums/name/:albumName`，保留来源分支前缀如 `/mine/albums/name/...`）。
4. **底栏三态本模块边界**：除根 `/library`、`/mine` 与 `/player` 外的所有非 `/settings` 页面采用 `mode-fab`（只显示 56dp 小唱片与进度环、无底座与侧槽、隐藏槽位移出焦点与读屏），精确 `/settings` 为 `mode-off`（无底栏控件）。根 `/library`、`/mine` 与 `/player` 的共享外壳锚点/侧槽暂保留现有 `FloatingNavBar` 行为，因为首页圆形改版与播放页属并行模块，全局三槽锚点与旧 shell 测试由导航模块统一替换；本文档、`STATUS.md` 与 `HANDOFF.md` 显式记录该未闭合依赖，不再笼统宣称底栏三态全部完成。`mode-fab` 唱片仅在 `isPlaying` 且非减少动态时旋转。
5. **主题与材质 token**：`AppColors` 扩展 `accentFg`（文字/图标强调色，与底色对比 ≥4.5）与 `accentSoft`（徽章底色）；新增 `AppMaterialStyle` `ThemeExtension` 承载 `AppMaterial`、拟态明暗双套阴影、玻璃模糊 sigma 与表面参数，显式对齐 `ColorScheme.primary/onPrimary/primaryContainer`，消除 `fromSeed` 与 `AppColors.accent` 分叉。共享卡片组件 `AppSurfaceCard`（圆角 16dp）：默认扁平描边、拟态双层阴影无描边、玻璃 0.88 半透明底 + 局部 `BackdropFilter` 模糊（仅用于 Mine/Settings/Appearance 等有界非长列表卡片；长列表流派卡用 `allowBlur: false` 保证滚动性能）。玻璃模式下 `scaffoldBackgroundColor` 透明并由 `MaterialApp.builder` 在 Navigator 背后绘制 accent 淡彩渐变，使毛玻璃模糊有真实背景可柔化。
6. **跟随壁纸与对比度**：原生通道封装进 `WallpaperAccentRepository`（UI 不直接调 `MethodChannel`），经 Provider 注入以便测试替换。壁纸色经对比度迭代归一使白字填充 `accent` ≥4.5，文字 `accentFg` 在亮/暗表面动态归一 ≥4.5。读取失败时明确保存 `AccentChoice.celadon` 并显示「无法读取壁纸主色，已回退青瓷」，文案与实际生效色一致。
7. **持久化存储值**：按交接规范写入 `system / zh-Hans / en / zh-Hant` 与 `default / mimic / glass`，读取兼容旧值 `zh` / `zh_Hant` / `neumorphic`；淡入淡出默认值维持已实现并测试的「默认关闭、2.0 秒」（markdown 未强制默认值，原型 `1.5s` 视为演示态），在此登记为明确决策。
8. **播放包络并发与中断**：`PlaybackAudioGateway.pause` 增加 `{bool immediate = false}`；`_transportSerial` 单调递增保护 `play/pause/load` 跨 await 续段；暂停淡出只有最新 serial 且仍无播放意图时才真正 `player.pause()`，且先暂停再复位音量；关闭开关取消挂起的暂停淡出时立即补 `player.pause()`；`deviceLost`/`focusLost` 由控制器传 `immediate: true`。
9. **多语言 locale 解析**：增加 `resolveAppLocale`（`localeResolutionCallback` 调用）：`zh` 在 `scriptCode == 'Hant'` 或 `countryCode ∈ {TW, HK, MO}` 时解析为 `zh_Hant`，其他 `zh` 为简体，`en` 为英文，不支持语言显式回退 `Locale('zh')`。
10. **详情交互**：`FilteredTracksPage` 移除排序按钮/面板与全局 `UndoFeedback`（`DESIGN.md:138,162` 全应用移除排序与撤销横幅）；流派详情复用清理后的 `FilteredTracksPage` 并附「去分类修改归属」引导文案。专辑详情新建独立沉浸模板：44% 头图与状态栏重叠、封面主色渐变铺满背景且接缝同色、吸顶返回与搜索圆钮、52dp accent「播放全部」（读取当前 `PlaybackMode` 起播，shuffle 模式随机起播且不改模式）、右侧批量图标进入 0 选可选态、「加入歌单」与「加入播放列表（追加当前 Queue）」两路径、取消/关闭歌单面板不清空已选、成功后退出选择态并显示页面内可手动关闭反馈条；页内搜索输入为空时下方结果区高度 0（只保留搜索栏与背景渐变），取消/系统返回先收搜索并归还焦点。

## 3. 验证门禁

- 工具链：`.tools/flutter-3.50.4`（Flutter 3.50.4 / Dart 3.14.4）。
- 依次执行：`flutter gen-l10n`（官方生成，孤儿文件已删）→ `dart format lib test` → `dart format --output=none --set-exit-if-changed lib test` → `flutter analyze`（0 issues，exit 0）→ `flutter test`（全量通过，以真实计数写入 `STATUS.md`/`CHANGELOG.md`）→ `python scripts/validate_design.py`（含新增 YAML 重复键/结构校验）→ Python `yaml.safe_load` 校验 `REQUIREMENTS.yaml` 解析后 REQ-005/007/016 为预期 P0。
- 提交后 push 到 `origin/design/mine-settings-v111`（不合并 `main`），查询 GitHub Actions `flutter-ci` 最新 run 结论并回写文档。真机安装与听感验收仍需维护者在本机或真机环境执行，未真机验证项如实标注未测。
