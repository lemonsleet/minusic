# 状态板

> 更新时间：2026-12-26。当前工作状态：`main`（`ecb949d`）已合入 M1.1、Flutter 3.50.4 升级与 v1.11.0 已确认视觉设计文档；分支 `design/mine-settings-v111` 已按 v1.11.0 落地「我的 + 设置」组并通过本地全量静态/测试门禁，尚未合入 `main`。tag 与正式发布仍冻结。

| 项 | 状态 | 下一步 |
|---|---|---|
| 主干与分支 | `main = ecb949d`（已含 v1.11.0 设计基线与 SDK 3.50.4 升级）；本地现有 4 个分支：`main`、`design/mine-settings-v111`（当前实现分支）、`design/mine-2221`、`design/circular-home-redesign`；分支清单以 `git branch --list` 为准 | 「我的 + 设置」分支经维护者验收/批准后由维护者决定合入 `main`，Agent 不擅自合并 `main` |
| M0 / 设计深化 / Flutter 技术方案 | 已批准 | 无方案变更先走维护者确认 |
| Flutter M1 Task 1–7 / M1.1 | 已实现并合入 `main`（历史真机 dogfood 结论基于旧 SDK 3.35.7） | 后续视觉与体验按 v1.11.0 模块方案重做 |
| SDK 升级 | Flutter 3.50.4 / Dart 3.14.4 / Gradle 9.5.0 / AGP 9.3.1 / compileSdk 37；本机构建需 JDK 21（`E:/deepseek-harness/work-workspace/.tools/jdk-21`），详见 `docs/eng/SDK-UPGRADE-3.50.md` | 在 Android 15 真机重跑播放/后台/断连/权限矩阵 |
| v1.11.0「我的 + 设置」实现 | 已落地并实测：我的页 2-2-2-1（真实计数、7 卡同尺寸骨架、歌单卡叠放封面）；流派页按原始标签 `raw_tag_value` 聚合（与预设分类分离、多值去重各计、未标注置后、手动覆盖不影响流派）与只读详情引导；专辑列表与 REQ-014 沉浸详情（44% 头图、封面取色渐变、按当前模式播放全部、0 选可进批量、加歌单/加当前队列、页内独立搜索空词下方零内容）；设置 4 组卡片与「关于与第三方许可」原地展开、淡入淡出滑杆乐观更新；多语言跟随系统/简/英/繁（各 **282** 条文案，官方 `gen-l10n` 生成，含 `zh-TW/HK/MO` 解析回退繁体）；淡入淡出包络并发/断连防外放修复；外观材质 token 与共享卡片（拟态阴影、玻璃模糊）、壁纸取色 Repository 与对比度归一（失败明确回退青瓷）；详情移除排序与全局撤销横幅；深色反馈横幅 token 对比度修复；非根/非 `/player` 非 `/settings` 页面已切 `mode-fab` 小唱片+进度环，精确 `/settings` 无底栏 | 上述 7 项设置均存 `settings_entries` 随本地备份导出/恢复（已核对备份黑名单仅 2 个权限标记） |
| 本分支自动验证（Flutter 3.50.4） | 本机 `.tools/flutter-3.50.4` 实跑：`dart format --output=none --set-exit-if-changed lib test` **0 changed（exit 0）**、`flutter analyze --no-pub` **No issues found!（exit 0）**、`flutter test --no-pub` **314/314 全部通过（exit 0）**；`python scripts/validate_design.py` 退出 0（含新增 YAML 重复键与 REQ-005/007/016 结构校验）。GitHub CI：本分支早期 5 次提交 CI 均因 `_cancelFade` 编译错误失败；修复代码提交 `8e89aae` 触发的 [flutter-ci run 51945796505](https://github.com/lemonsleet/minusic/actions/runs/51945796505) 已于 2026-12-26 实跑 **success**（含官方 `gen-l10n`、format 检查、`analyze`、全量 `flutter test`、`gradlew testDebugUnitTest` 与 `flutter build apk --debug` 全链路通过） | 后续代码修改仍需保持对应提交 CI 全绿；release APK 构建未在本轮重跑（升级期历史 release 构建见 SDK 文档） |
| 历史验证结果说明（非本分支成绩） | `format` 0 changed、`analyze` 0 issues、`287/287` 与原生 lint/release 通过、CI `51890863121` success 均为 **`main` 早期提交 `f2d3b8d`** 的历史结果，与当前分支 314 个用例无关 | 阅读表格时勿把 `f2d3b8d` 数字当本分支结果 |
| 未闭合设计边界（明确留后续模块） | ① 根 `/library`、`/mine` 的 Tab 栏纯图标/选中胶囊/R34 贝塞尔底座样式与 `/player` 播放页底栏小唱片化：沿用共享旧 `FloatingNavBar` 的 root/player 分支（避免与并行首页圆形改版/播放页模块冲突），`AGENTS.md` 已写三态目标；② `/genres`、`/artists` 列表旧行样式与歌手沉浸详情未改（公共组件 `CategoryCoverCard`、`CircleBrowseItem` 已抽出备用）；③ 分类计数沿用「有歌曲的分类数」，流派计数与流派页可见卡数一致；④ 旧手动脚本 `scripts/prototype_behavior_check.js` 含旧槽位断言，未接入 CI、未更新 | 按各模块方案继续实现；导航模块统一替换根 Tab 栏与 `/player` 底栏三态后更新 `FloatingNavBar` 剩余分支与旧 shell 测试 |
| 根规范与产品文档同步 | 根 `AGENTS.md` 已同步 v1.11.0 P0 范围（暗色/多语言/专辑流派不再属「禁止提前实现」）、分组设置、明暗与材质 token、三态目标；`REQUIREMENTS.yaml` 已清理 REQ-005/007/016 重复键（PyYAML 解析与脚本双验通过）；`CHANGES.md`、`FUTURE-PAGES.md`、`ARCHITECTURE.md`、`INDEX.md`、`approved.md`、`IMPLEMENTATION-HANDOFF.md`、`HANDOFF.md`、`CHANGELOG.md` 已同步；修复方案见 `docs/superpowers/plans/2026-12-26-mine-settings-v111-repair-plan.md` | 新文档持续登记 `INDEX.md` |
| 项目级 Skills | 22 个收敛于 `.dsh/skills/`，11 个不适用件归档于 `E:/deepseek-harness/_archive/2026-12-25-flutter-skills-cleanup/` | 按任务阶段加载，不无关调用 |
| 真机与发布 | 旧 SDK 下 `0.2.0+4` 已装机验证（历史）；Flutter 3.50.4 与 v1.11.0 新 UI **未做真机安装验证**（未做听感/壁纸 API 26 回退/真机 `zh-TW` locale 实测） | **不打 tag、不建 GitHub Release、不正式分发、不擅自合 `main`**，直到维护者当次批准 |

权威报告：`docs/qa/reports/2026-12-25-m11-ux-firefighting.md`、`docs/eng/SDK-UPGRADE-3.50.md`；交接：`docs/HANDOFF.md`；修复方案：`docs/superpowers/plans/2026-12-26-mine-settings-v111-repair-plan.md`；证据：`docs/qa/evidence/MANIFEST.md`。

验证边界：未重跑千级曲库真机、SAF 全链路真机、TalkBack 真机、蓝牙断连实体机、API 26–34 实体机；代码中保留 `package:flutter/material.dart` 并加行级 `ignore: deprecated_member_use`（Flutter 3.50 库级弃用，未迁 `material_ui`）。