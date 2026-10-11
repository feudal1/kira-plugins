# kira-plugins（KiraAI 插件集）

KiraAI（本地 AI 助手，独立部署）的插件工程集合，从原 `code` 单体仓库拆分，保留 git 历史。
每个插件一个目录（`plugin/` 实现 + `scripts/` 辅助脚本）：

- `webchat plugin/` — 把 KiraAI 大脑（人设、记忆、工具流水线）暴露成本地 HTTP API，
  让 ZCode / 终端成为聊天窗口（`POST /api/plugin/webchat_plugin/send`）
- `kara plugin/`、`shy plugin/`、`restart plugin/`、`zcode plugin/`、`feudal_kira plugin/` — 各角色/功能插件

配套件：

- `QQBOT_BRIDGE.md` — QQ 机器人桥接说明；`qqbot_start.bat` / `kira_up.bat` — 启动脚本
- `dll-plugins.example.json` — DLL 插件注册示例配置

各插件用法见各自目录内 README。
