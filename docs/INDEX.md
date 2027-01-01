# 文档索引（单一事实来源）
| 路径 | 用途 | 状态 |
| docs/qa/reports/2026-12-30-p0-ux-batch.md | 2026-12-30 P0 UX 批次真机验收与小唱片路由根因报告 | approved |
|---|---|---|
| CONTRIBUTING.md | 维护者与 AI 的贡献、验证和完成约定 | approved |
| docs/HANDOFF.md | 跨会话交接 | 常更 |
| docs/STATUS.md | 进度/阻塞 | 常更 |
| docs/CONVENTIONS.md | 文档/协作规范 | approved |
| docs/eng/AGENT-WORKFLOW.md | 单人会话执行与跨会话接续流程 | approved |
| docs/eng/MULTI-AGENT-WORKFLOW.md | 多 Agent 并行协作规范（隔离/所有权/集成） | review(待批准) |
| docs/superpowers/specs/2026-12-31-hyperos-charging-ring-flutter-design.md | 播放页唱片区域替换为 HyperOS 全息玻璃充电环（HolographicChargingRing）参考逆向分析与 Flutter/GLSL 技术方案 | approved |
| docs/superpowers/specs/2026-12-31-holographic-ring-rhythm-sync-design.md | HolographicChargingRing 音乐节奏自适应律动（BPM 平滑变速呼吸 / 鼓点波纹双形态、免麦克风权限低功耗离线预分析、三方库实包调研对比） | superseded(已并入开源插件包方案) |
| docs/superpowers/specs/2026-12-31-holographic-ring-open-source-package-design.md | 开源 Flutter 插件包 holographic_ring（光学玻璃环 + 免麦克风离线节拍律动）与 minusic 外部接入跨会话施工交接方案（交指定独立会话实施） | approved(包已 push v0.1.0 并完成审查后真机回归；minusic 分支已 push；合并 main 与 pub.dev 发布待维护者确认) |
| docs/qa/reports/2026-12-31-hyperos-charging-ring.md | 播放页唱片区域替换为 HolographicChargingRing 实施与验证报告（全部门禁 exit 0，小米真机 Impeller Vulkan 实测） | verified-pending-owner-visual-review |
| docs/qa/evidence/2026-12-31-hyperos-charging-ring/README.md | 玻璃充电环参考并排对比图、真机 Demo/播放页截图与语义树证据索引（含 SHA-256 与环境元数据） | current |
| docs/qa/reports/2026-12-31-holographic-ring-pkg.md | 开源插件包 holographic_ring 与 minusic 外部接入实施与验证报告（含 §11 审查后真机回归与 git tag v0.1.0 门禁补记） | review(包 v0.1.0 与 minusic 分支已 push；52d66ca 已装机回归；未合并 main/未 pub 发布) |
| docs/qa/evidence/2026-12-31-holographic-ring-pkg/README.md | holographic_ring 开源包与 minusic 接入精选证据索引（含逐文件 SHA-256、审查红绿记录、外部覆盖安装正式包只读证据） | current |
| docs/qa/evidence/2027-01-01-hr-pkg-postfix-regression/README.md | 审查修复后包 `52d66ca` 在 `.ringdemo` 的真机回归与清理证据索引（含 `getAudioFileStat`/新 uriHash/冷暖缓存/seek 与逐文件 SHA-256） | current |
| docs/templates/HANDOFF.md | 跨会话交接模板 | approved |
| docs/product/PRD.md | 产品规划 | approved |
| docs/product/REQUIREMENTS.yaml | 需求清单 | draft |
| docs/product/ROADMAP.md | 里程碑 | draft |
| docs/product/CHANGES.md | 需求变更 | 持续 |
| docs/product/M0-DECISIONS.md | M0 决策 | approved |
| docs/product/M0-VALIDATION.md | M0 验证 | 部分执行 |
| docs/product/FUTURE-PAGES.md | 剩余后置候选（歌词/歌手头像等；外观/语言/专辑已移入 P0 的历史说明见文内） | proposed(剩余项不影响P0) |
| docs/adr/ | 决策记录 | accepted |
| docs/design/DESIGN.md | 设计系统/组件/适配 | approved(2026-12-29 四份定版设计已同步原型与文档，Flutter 未实现；进度见 STATUS.md) |
| docs/design/PAGES.md | P0 页面/路由/状态矩阵 | approved(2026-12-29 四份定版设计已同步原型与文档，Flutter 未实现；进度见 STATUS.md) |
| docs/design/FLOWS.md | 五条主流程与异常分支 | approved(2026-12-29 四份定版设计已同步原型与文档，Flutter 未实现；进度见 STATUS.md) |
| docs/design/UX.md | Android 跨页交互契约 | approved(2026-12-29 四份定版设计已同步原型与文档，Flutter 未实现；进度见 STATUS.md) |
| docs/design/UX-desktop-baseline.md | 桌面基线 | archived |
| docs/design/IMPLEMENTATION-HANDOFF.md | 设计→开发唯一入口 | approved(2026-12-29 四份定版设计已同步原型与文档，Flutter 未实现；进度见 STATUS.md) |
| docs/design/MOTION.md | 动效、打断与减少动态契约 | approved(2026-12-29 四份定版设计已同步原型与文档，Flutter 未实现；进度见 STATUS.md) |
| docs/design/A11Y.md | 无障碍与适配验收 | approved(2026-12-29 四份定版设计已同步原型与文档，Flutter 未实现；进度见 STATUS.md) |
| docs/superpowers/specs/2026-12-23-compact-persistent-player-nav-design.md | 紧凑导航与原位播放控制设计 | approved |
| docs/superpowers/plans/2026-12-23-compact-persistent-player-nav.md | 紧凑导航历史施工计划 | superseded |
| docs/superpowers/specs/2026-12-23-contextual-player-controls-design.md | 上下文底部控制与无 Toast 播放页设计（其零 Toast 条款已被 v1.12.0 取代） | approved(部分 superseded) |
| docs/superpowers/specs/2026-12-27-toast-dialog-system-design.md | Toast 与 Dialog 弹窗系统设计（顶部重要/底部消息、明暗 token、不占布局） | approved |
| docs/superpowers/specs/2026-12-27-motion-haptics-spring-draft.md | 弹簧滚动与触感反馈契约草案（已全部合入 MOTION.md v1.13.0/v1.14.0） | superseded |
| docs/superpowers/plans/2026-12-27-toast-dialog-overlay-implementation.md | Toast 与 Dialog Flutter 实施计划（Task 0–7 TDD、迁移清单、门禁与真机） | review(待维护者批准执行) |
| docs/superpowers/specs/2026-12-30-p0-ux-batch-design.md | P0 UX 批次修复与视觉统一设计与技术方案（Tabbar/小唱片/首页/播放页/通知条/Sheet/配色背景/英文排版/多语言英文模板/Lucide 图标） | approved（维护者已确认实施；候选过程稿见 design/p0-ux-candidates/） |
| docs/superpowers/plans/2026-12-23-contextual-player-controls.md | 上下文底部控制历史施工计划 | superseded |
| docs/superpowers/specs/2026-12-23-player-density-startup-settings-design.md | 播放区下沉、启动与设置精简设计 | approved |
| docs/superpowers/plans/2026-12-23-player-density-startup-settings.md | 播放区、启动与设置施工计划 | superseded |
| docs/superpowers/specs/2026-12-23-flutter-technical-design.md | Flutter 技术设计 | approved(方向) |
| docs/superpowers/plans/2026-12-23-flutter-technical-implementation.md | Flutter M1 实施计划 | active(Task 1–7 实现与 RC 验证完成，待维护者批准正式发布) |
| docs/superpowers/plans/2026-12-25-flutter-task7-release-candidate.md | Task 7 全量验收与发布候选实施计划 | completed(发布与合并冻结，体验救火优先) |
| docs/superpowers/plans/2026-12-25-m11-ux-firefighting.md | M1.1 体验救火冲刺方案（扫描状态机、点歌队列与首屏收敛） | completed-dogfood-pending |
| docs/superpowers/plans/2026-12-25-multi-agent-parallel-waves.md | M2 首批候选多 Agent 并行波次计划（歌词/专辑封面/外观语言） | review(待批准范围) |
| docs/superpowers/plans/2026-12-26-mine-settings-v111-repair-plan.md | v1.11.0「我的 + 设置」修复与补齐模块方案（口径决策与边界） | active（维护者指示「开始修吧」后按本方案实施） |
| docs/superpowers/plans/2026-12-27-sheet-song-edit-player-redesign.md | BottomSheet 面板内下拉、歌曲编辑与歌词导入、歌曲详情与网易云式黑胶播放页改造方案 | active（维护者本轮明确指令确认） |
| docs/superpowers/plans/2026-12-27-tabbar-prototype-parity.md | Tab 栏原型还原（三态/几何/配色/进度环）、小唱片点击续播、播放页纯色按钮与飞入变形实施契约（20:19 修订） | implemented（5637654 已合入 main d2f580d，v7 已安装，真机体验验收待维护者） |
| docs/superpowers/plans/2026-12-24-flutter-task5-browse-collections.md | Task 5 浏览、收藏、最近、歌单、分类与来源恢复实现契约 | completed |
| docs/superpowers/plans/2026-12-24-flutter-task6-settings-backup.md | Task 6 精简设置、本地备份、恢复预览、安全备份与事务回滚 | completed |
| docs/arch/ARCHITECTURE.md | feature-first 技术架构 | approved |
| docs/arch/DATA.md | Drift 数据与迁移 | approved |
| docs/arch/API.yaml | 内部模块与平台接口 | approved |
| docs/arch/SECURITY.md | 权限、隐私与安全边界 | approved |
| docs/arch/SLO.yaml | 性能预算候选值 | draft |
| docs/arch/schema.sql | Drift DATA v2 关系示意（非执行脚本） | review |
| docs/design/approved.md | 视觉方向与审批状态 | approved(v1.11.0 视觉基线 + v1.12.0 弹窗契约已确认；Flutter 部分落地中，见 STATUS.md) |
| docs/design/tokens.json | 设计令牌权威源 | approved(v1.11.0 视觉基线 + v1.12.0 弹窗契约已确认；Flutter 部分落地中，见 STATUS.md) |
| docs/design/tokens.css | 原型令牌镜像 | approved(v1.11.0 视觉基线 + v1.12.0 弹窗契约已确认；Flutter 部分落地中，见 STATUS.md) |
| docs/design/prototype.html | 当前可交互设计原型 | review(v1.13：统一面板下拉/左图标右文字、歌曲编辑、详情重做、黑胶播放页、移除分类流派、歌单内嵌我的；见 v1.13 规格) |
| docs/design/v1.13-prototype-change-spec.md | v1.13 原型改造规格与浏览器验证记录（仅 docs，未改代码） | review(待维护者确认) |
| docs/eng/CONVENTIONS.md | 工程约定 | approved |
| docs/eng/UI-LIBRARY.md | 项目内自建 UI 库：tokens 映射、组件 API、迁移规则（后续可见 UI 优先使用库中组件，禁止裸用 Material 默认视觉与 `Icons.*`） | approved |
| docs/eng/RELEASE.md | 发布要求（含回滚约束修正） | approved |
| docs/eng/SDK-UPGRADE-3.50.md | Flutter 3.50.4 / Dart 3.14.4 SDK 与依赖链升级方案及验证记录 | in-progress |
| docs/release/RUNBOOK.md | 发布、签名、覆盖升级与安全回滚 Runbook | current |
| docs/release/PRIVACY.md | 隐私政策（0.2.0，含合并 Manifest 无 INTERNET 核查） | current |
| docs/release/LICENSES.md | 第三方许可说明（含 Media3/AndroidX 与 FFmpeg 边界） | current |
| docs/release/notes/0.2.0.md | minusic 0.2.0+3 发布候选版本说明 | release-candidate |
| docs/eng/ | 计划/规范/测试/发布 | draft |
| docs/qa/BUGS.md | 缺陷 | 持续 |
| docs/qa/reports/2026-12-27-sheet-song-edit-player.md | BottomSheet 下拉、歌曲编辑与歌词导入、详情与黑胶播放页真机与自动验证报告 | current |
| docs/qa/reports/2026-12-27-tabbar-prototype-parity.md | Tab 栏原型还原、小唱片点击续播与飞入变形验收报告（359 项自动化通过；v7 实机验证暂停态续播与纯色按钮） | current（device-smoke-verified） |
| docs/qa/evidence/2026-12-27-sheet-edit-player/README.md | 上述改动的 8 张真机验收截图、环境/哈希元数据与清理记录 | current |
| docs/qa/evidence/README.md | 项目证据元数据与提交前清理规范 | approved |
| docs/qa/evidence/MANIFEST.md | QA 证据登记清单（Task 7 截图与测试来源） | current |
| docs/qa/reports/2026-12-25-flutter-task7-release-candidate.md | Task 7 全量验收、双版本真机升级/降级、签名门禁与独立复核报告 | current |
| docs/qa/reports/2026-12-25-m11-ux-firefighting.md | M1.1 非破坏扫描、点歌队列、首屏收敛与真机 dogfood 验证 | current |
| docs/qa/reports/2026-12-24-flutter-task2-library-scanning.md | Task 2 实现、自动验证与真机阻塞 | current |
| docs/qa/reports/2026-12-24-flutter-task3-playback-engine.md | Task 3 实现、复核、自动验证与真机阻塞 | current |
| docs/qa/reports/2026-12-24-flutter-task4-app-shell-player.md | Task 4 AppShell、固定三槽、播放页与自动验证 | current |
| docs/qa/reports/2026-12-24-flutter-task5-browse-collections.md | Task 5 浏览、收藏、最近、歌单、分类、来源恢复与设备集成验证 | current |
| docs/qa/reports/2026-12-24-flutter-task5-independent-review.md | Task 5 独立代码/设计复核、13 组 Important 修复与 205 项验证 | current |
| docs/qa/reports/2026-12-24-flutter-task6-settings-backup.md | Task 6 精简设置与本地备份恢复、两轮独立复核修复与 255 项自动验证 | current |
| docs/release/ | 发布/隐私/许可 | draft |
| scripts/validate_design.py | 设计 Tokens/页面/流程/原型/弹窗契约/链接检查 | active |
| docs/qa/reports/2026-12-28-main-health-batch-d.md | main 健康修复批次 D（UI/设计契约/P2）：698e21f 差异冻结清单、搜索恢复、契约组件、P2 与残余 | current（本地 batch-d-ui，未推送/未合并，真机未测） |
| docs/qa/reports/2026-12-27-toast-dialog-design.md | v1.12.0 弹窗系统设计原型与契约验证报告 | current |
| .agents/skills/README.md | 项目级 Skills 清单、使用约定与来源（22 个，Flutter 3.35.7/Dart 3.9.2 口径） | current |
规则：新文档登记本索引；superseded 保留并链接替代者。
注：docs/archive/08-… 为被本 INDEX 取代的旧索引；HANDOFF.md(原00) 为历史交接，当前以 INDEX/STATUS 为准。
