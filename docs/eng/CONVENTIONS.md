# 编码规范
- 分层 UI/Logic/Data；领域纯Dart无插件依赖；平台适配可替换。
- 状态：Riverpod/Provider；路由 GoRouter；列表虚拟化。
- lint: flutter_lints+strict；CI: analyze+test+build。
- 分支：M1 用 feat/task-*，多 Agent 并行用 feat/w*（见 MULTI-AGENT-WORKFLOW.md）；commit 规范；提交即 push 按维护者全局授权，合并 main/打 tag/发布需当次批准。
