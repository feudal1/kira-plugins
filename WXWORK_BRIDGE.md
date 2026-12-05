# 微信客服桥（wxwork_bridge）→ game-buddy 陪玩

把个人微信里的「微信客服」会话桥到本机 AI 陪玩（8797）。**纯主动拉取架构**（`kf/sync_msg` 轮询，每 8 秒），不需要公网 IP / 内网穿透 / InfinityFree——家里 CGNAT 也能用。

```
你的微信（客服会话）→ 腾讯云端 → PC 轮询拉取 → 截屏 + POST 8797/api/chat（source=wechat）
                                          ↓
            微信收回复 ← kf/send_msg ← 陪玩 AI（角色卡人设）回答
```

- 陪玩没在跑时回复「连不上陪玩接口」（同 QQ 桥语义，开个游戏或手动启动 game-buddy 即可）
- 未认证企业限制：累计 100 个客户 / 10 个客服号——个人用绰绰有余
- 客服会话支持微信内**转发**文字/图片/文件进去（v1 只处理文字，其他类型回「看不懂」提示）

## 一次性配置（手机+电脑操作约 15 分钟）

1. 企业微信 App/官网 →「**全新创建企业**」（不要用「个人组建团队」——团队模式没有管理后台）。企业名随意，不需要营业执照，未认证即可。
2. 管理后台 `我的企业 → 企业信息` 最底部 → **CorpID**（形如 `ww_xxxx`）。
3. `应用管理 → 自建 → 创建应用` → 拿 **AgentId** 和 **Secret**（Secret 推送到企业微信 App）。
4. `微信客服` → 创建一个客服账号 → 在「通过 API 管理」里启用，并把第 3 步的自建应用加进「可调用接口的应用」。
5. 个人微信扫客服号的二维码（或点接待链接）进入会话，先发一条消息。
6. 把CorpID/Secret写进 `E:\code\python-tools\.env`（已 gitignore）：

```text
WXWORK_CORPID=ww_xxxx
WXWORK_SECRET=xxxx
# 多个客服号时才需要指定：
# WXWORK_KFID=wk_xxxx
# 安全锁（强烈建议）：第一次发消息后从 wxwork_bridge.log 里抄自己的 external_userid
# WXWORK_EXTERNAL_USERID=wm_xxxx
```

## 检查与启动

```powershell
cd E:\code\python-tools
.venv\Scripts\python.exe -m wxwork_bridge doctor   # 会列出客服账号
.venv\Scripts\python.exe -m wxwork_bridge start    # 手动前台跑
```

## 开机自启

```powershell
powershell -ExecutionPolicy Bypass -File E:\code\kira-plugins\register-wxwork-task.ps1 -Test
# 卸载：加 -Unregister
```

登录后无窗口常驻（`wxwork_boot.ps1` 守护，崩溃 10 秒自动重拉），日志 `python-tools\wxwork_bridge.log`。

## 行为细节

- **首次启动静默跳过历史积压**（sync_msg 会吐出 3 天内的消息），不会突然回复旧消息；游标持久化在 `E:\my_data\wxwork_bridge_state.json`。
- 每条消息截一次桌面图（`E:\my_data\qqbot_screenshots`，与 QQ 桥共用目录）随消息发给陪玩，回复超 1000 字自动分段。
- 未配 `WXWORK_EXTERNAL_USERID` 时任何客户的消息都会触发回复——个人客服号基本只有你自己，但建议尽早锁定。
