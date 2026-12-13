# QQBot 截图与 Harness 桥

`qqbot_bridge` 是一个本机 QQ C2C 入口：每条消息只截一次桌面图，然后把同一张图交给配置的 harness。

**聊天记录云同步（2026-12-13）**：电脑端每轮回复后把「用户 + 回复」push 到
`https://feudal.ifree.page/qqbot/api.php`（`device=pc`），和手机 APK 共用同一份记录。
凭据在 `python-tools/.env` 的 `QQBOT_CLOUD_URL` / `QQBOT_CLOUD_KEY` / `QQBOT_CLOUD_FTP_*`
（由 `E:\code\qqbot-android\scripts\make-config.mjs` 补）。看历史：

```powershell
cd E:\code\python-tools
.venv\Scripts\python.exe -m qqbot_bridge history --limit 100
.venv\Scripts\python.exe -m qqbot_bridge history --html E:\my_data\qqbot_history.html   # 本地 HTML，HTTP 不通走 FTP
```

手机常驻版（电脑不在线也能聊）见私有仓库 **qqbot-android**（APK 自带模型 key、直接连 QQ 网关）；
两边各自独立在线，历史按消息 id 合并去重。

## 群消息（2026-12-13，用户群 767062338）

`app` 里同一个 botpy 连接顺带接 QQ 群：`python-tools/qqbot_bridge/group.py`。

- **回谁**：群主（自己，`member_role=owner`）发的每条都回；别人发的只有 @机器人 或 @群主 才回；
  其余消息只进「最近群聊」上下文（默认 6 条），不插话。机器自己的消息、其它群、60 秒前的旧消息都跳过。
- **怎么回**：群消息 → game-buddy `8797 /api/chat`（`source=qqgroup`，人设/记忆/话题台账都共用，
  电脑开着就照常上字幕 + 津风朗读）；陪玩没在跑时退回工作助手 chat-proxy 8787 纯文本，仍然回
  （chat-proxy 必须点名 `provider`，默认读 `game-buddy/app/config.json` 的 `ai_provider`，
  不点名会报 `Missing DEEPSEEK_API_KEY`）。
  回复走**被动回复**（带原消息 msg_id），一条消息最多 5 段，不占每日主动消息额度。
- **群 openid**：QQ 只给 `group_openid`（不是群号），第一次收到群消息时自动锁定并写
  `E:\my_data\qqbot_group\state.json`；同时在网络层记下群主的 `member_openid`（别人 @群主 才能认出来）。
  想换群/重学：删掉这个 json，或在 `.env` 写 `QQBOT_GROUP_ID=<group_openid>`。
- **QQ 那边必须开两处**（不开就只有 @机器人 能收到，自己发的收不到）：
  1. 把机器人拉进群 767062338（群主操作；机器人未上线时只能在开放平台沙箱群里用）；
  2. 手机 QQ → 该群 → 群成员 → 点机器人头像 → 右上角设置 →
     「机器人可获取的群聊消息范围」选**获取群内全部消息**（顺手打开「主动在群聊内发言」）。
     开完群里任意一条消息都会推 `GROUP_MESSAGE_CREATE`（botpy 1.2.1 没这个解析器，
     `install_group_parsers()` 把两种群事件都原样交给 `on_group_raw`）。
- 调试：日志搜「群 openid 已锁定」「群消息不进回复」「群消息已回」；自验
  `.venv\Scripts\python.exe -m unittest qqbot_bridge.test_group -v`。
- 手机 APK 侧暂不接群（电脑不在线时群里没人回），需要时再照这套规则加。

默认后端是 `buddy`（2026-12-05 起）：QQ 消息 + 桌面截图直接 POST 到 game-buddy 陪玩的 `http://127.0.0.1:8797/api/chat`（`source=qq`），由陪玩 AI（角色卡人设）回答，回复进字幕+TTS+对话历史。**陪玩没在跑时回复连不上**——陪玩是游戏进程驱动的，要常驻用 game-buddy `register-boot-task.ps1`。可用 `QQBOT_BUDDY_URL` / `QQBOT_BUDDY_TIMEOUT`（默认 120s）调整。

旧后端仍可用：`QQBOT_HARNESSES=glm,codex,cursor` 让 GLM/ZCode、Codex 和 Cursor Agent 并行分析同一张截图（可与 buddy 混排，如 `buddy,glm`）。三者默认只读/规划，不会因为 QQ 里一句闲聊就改文件。Cursor CLI 首次使用前，在终端执行 `agent login` 完成登录；也可以用 `QQBOT_HARNESSES=glm,codex` 暂时关闭 Cursor。

## 首次配置

在 `python-tools/.env` 写入本机 QQ 官方 Bot 凭据（已 gitignore，不要提交）：

```text
QQBOT_APPID=你的AppID
QQBOT_SECRET=你的Secret
```

## 开机自启（2026-12-05 起本机已注册）

```powershell
powershell -ExecutionPolicy Bypass -File E:\code\kira-plugins\register-qqbot-task.ps1 -Test   # 注册并立即试跑
# 卸载：加 -Unregister
```

登录后无窗口常驻（`qqbot_boot.ps1` 守护，崩溃 10 秒自动重拉），日志看 `python-tools/qqbot_bridge.log`。**安全提示**：不配 `QQBOT_ALLOWED_OPENID` 时谁都能跟机器人聊（能看到你桌面截图的分析）；第一次给自己发条消息，日志里会打出你的 openid，写进 `python-tools/.env` 的 `QQBOT_ALLOWED_OPENID=` 然后重启任务即可锁定。

### 登录报 11298「接口访问源IP不在白名单」

任务和守护脚本没问题，是 QQ 开放平台把人家的调用 IP 挡了：家宽公网 IP 是动态的，平台侧白名单里还是老 IP。报错长这样：

```text
接口请求异常，请求连接: https://api.sgroup.qq.com/users/@me, 错误代码: 401,
返回内容: {'message': '接口访问源IP不在白名单', 'code': 11298, 'err_code': 40023002}
```

处理：去 [QQ 开放平台](https://q.qq.com/qqbot/) 选中该机器人 → 开发设置 → IP 白名单，把当前公网 IP（`Invoke-RestMethod https://myip.ipip.net` 查）加进去；家庭动态 IP 干脆把白名单清空（留空 = 不限制），否则每次拨号变 IP 都会掉线。改完重启任务：

```powershell
Stop-ScheduledTask -TaskName 'QQ机器人-开机启动'
Start-ScheduledTask -TaskName 'QQ机器人-开机启动'
```

`qqbot_boot.ps1` 识别到这个错误会退避 5 分钟再试，不会每 10 秒撞一次接口。

也可以直接设置同名环境变量。QQ 官方 botpy 的 C2C 回调使用 `message.author.user_openid`，不是 QQ 数字号码；`102653349` 可以作为你要测试的 QQ 账号，但不能直接写入 `QQBOT_ALLOWED_OPENID`。让这个账号先给 Bot 发一条消息，确认回调后再按 openid 做白名单。

安装依赖并检查：

```powershell
cd E:\code\python-tools
.venv\Scripts\python.exe -m pip install -r requirements.txt
.venv\Scripts\python.exe -m qqbot_bridge doctor
```

启动：

```bat
E:\code\kira-plugins\qqbot_start.bat
```

不连接 QQ 的本地测试：

```powershell
cd E:\code\python-tools
.venv\Scripts\python.exe -m qqbot_bridge dry-run "看看当前桌面，并告诉我下一步该做什么"
```

如果确实要让 GLM/ZCode 执行用户明确要求的代码任务，再设置：

```text
QQBOT_ALLOW_EDIT=true
QQBOT_GLM_MODE=build
```

Codex 的 `QQBOT_CODEX_SANDBOX` 也可以改成 `workspace-write`，但建议只在明确需要时打开。
