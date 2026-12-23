# 开发计划（M1）

> 技术方案与开工已获维护者批准；当前从 Task 1 工程骨架开始逐任务验收。

## 权威入口

- 技术设计：`docs/superpowers/specs/2026-12-23-flutter-technical-design.md`
- 实施计划：`docs/superpowers/plans/2026-12-23-flutter-technical-implementation.md`
- 架构/数据/接口：`docs/arch/ARCHITECTURE.md`、`DATA.md`、`API.yaml`

## 阶段顺序

1. 工程骨架与质量基础设施。
2. 权限、MediaStore 扫描与 Drift 曲库。
3. 播放引擎、后台与恢复。
4. AppShell、固定三槽与播放页。
5. 浏览、收藏、最近、歌单与来源恢复。
6. 精简设置与本地备份恢复。
7. 全量验收与发布候选。

每任务有独立接口、失败测试、实现与验收；未通过当前阶段门禁不扩范围。测试命令与证据要求见 TEST-PLAN。