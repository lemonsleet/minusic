# 文档与协作规范
- 格式：md+YAML frontmatter(id/title/status/owner/version/updated/supersedes/tags)。
- 事实用结构化：tokens=DTCG json；接口=OpenAPI；数据=SQL；矩阵=表。
- 图即代码 mermaid；稳定 ID REQ/ADR/BUG/DOC；相对链接不复制正文。
- 状态机 draft→review→approved→superseded→archived。
- 命名：目录小写；ADR 四位编号；需求 REQ-xxx。
- 当前协作：单人 + AI 顺序会话；台账 STATUS；gate 物化文件；会话接续按 eng/AGENT-WORKFLOW.md，交接使用 templates/HANDOFF.md。多 Agent 并行写任务按 eng/MULTI-AGENT-WORKFLOW.md（待批准）执行任务所有权与集成规则。
