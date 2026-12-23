# minusic · 本地音乐播放器（Android · Flutter）
离线/无账号/不改原文件的本地音乐播放器。当前：Task 1 工程骨架已完成本地验证；下一步为 Task 2 权限、MediaStore 扫描与 Drift 曲库。

正式技术栈：feature-first、Riverpod、go_router、Drift、Kotlin MediaStore、just_audio_background。探针 `m0-android-probe` 仅作验证参考，不在本仓库。
## 接续
1 docs/INDEX.md（地图）→ docs/STATUS.md（进度）→ docs/HANDOFF.md（交接）。
2 设计权威 docs/design/；技术 docs/arch/；产品 docs/product/。
3 审批设计后按 docs/eng/PLAN.md + docs/design/IMPLEMENTATION-HANDOFF.md 开发。

协作：CONTRIBUTING.md；会话接续：docs/eng/AGENT-WORKFLOW.md；交接模板：docs/templates/HANDOFF.md。
## 结构
```
app/ Flutter Android 产品工程
docs/ INDEX STATUS HANDOFF CONVENTIONS
  product/ PRD REQUIREMENTS ROADMAP CHANGES M0-*
  adr/ 0001..
  design/ DESIGN PAGES FLOWS tokens prototype UX MOTION A11Y IMPLEMENTATION-HANDOFF approved selected/ exploration/ previews/
  arch/ ARCHITECTURE DATA schema.sql API.yaml SECURITY SLO.yaml
  eng/ PLAN CONVENTIONS AGENT-WORKFLOW TEST-PLAN RELEASE
  templates/ HANDOFF
  qa/ BUGS reports/
  release/ RUNBOOK PRIVACY LICENSES notes/
```
约定：先文档确认再编码；旧版归档不删；单一事实来源见 INDEX。

## 许可证

本项目采用 [MIT License](LICENSE)；第三方依赖许可见 [docs/release/LICENSES.md](docs/release/LICENSES.md)。
