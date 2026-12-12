# qqbot_bridge 常驻守护：崩了 10 秒后自动重拉，输出进 qqbot_bridge.log。
# 由 register-qqbot-task.ps1 注册成登录任务（conhost --headless 无窗口）。
# 注意：登录被 QQ 拒（错误码 11298 / 源IP不在白名单）是配置问题，重拉没用，
# 此时退避 5 分钟再试，免得每 10 秒撞一次接口把 IP 风控搞得更糟。
$ErrorActionPreference = 'Continue'
$root = 'E:\code\python-tools'
$log = Join-Path $root 'qqbot_bridge.log'
$py = Join-Path $root '.venv\Scripts\python.exe'
Set-Location $root

while ($true) {
  try {
    if ((Test-Path $log) -and (Get-Item $log).Length -gt 5MB) {
      Move-Item $log "$log.old" -Force
    }
    "=== $(Get-Date -Format s) qqbot_bridge start ===" | Out-File $log -Append -Encoding utf8
    & $py -m qqbot_bridge start *>&1 | Out-File $log -Append -Encoding utf8
    $tail = @(Get-Content $log -Tail 15 -Encoding utf8 -ErrorAction SilentlyContinue)
    if ($tail -match '11298|不在白名单|not in whitelist') {
      "=== $(Get-Date -Format s) blocked by QQ IP whitelist, retry in 300s ===" | Out-File $log -Append -Encoding utf8
      Start-Sleep -Seconds 300
      continue
    }
    "=== $(Get-Date -Format s) exited, restart in 10s ===" | Out-File $log -Append -Encoding utf8
  } catch {
    "=== $(Get-Date -Format s) guard error: $_ ===" | Out-File $log -Append -Encoding utf8
  }
  Start-Sleep -Seconds 10
}
