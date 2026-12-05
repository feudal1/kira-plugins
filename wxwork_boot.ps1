# wxwork_bridge 常驻守护：崩了 10 秒后自动重拉，输出进 wxwork_bridge.log。
# 由 register-wxwork-task.ps1 注册成登录任务（conhost --headless 无窗口）。
$ErrorActionPreference = 'Continue'
$root = 'E:\code\python-tools'
$log = Join-Path $root 'wxwork_bridge.log'
$py = Join-Path $root '.venv\Scripts\python.exe'
Set-Location $root

while ($true) {
  try {
    if ((Test-Path $log) -and (Get-Item $log).Length -gt 5MB) {
      Move-Item $log "$log.old" -Force
    }
    "=== $(Get-Date -Format s) wxwork_bridge start ===" | Out-File $log -Append -Encoding utf8
    & $py -m wxwork_bridge start *>&1 | Out-File $log -Append -Encoding utf8
    "=== $(Get-Date -Format s) exited, restart in 10s ===" | Out-File $log -Append -Encoding utf8
  } catch {
    "=== $(Get-Date -Format s) guard error: $_ ===" | Out-File $log -Append -Encoding utf8
  }
  Start-Sleep -Seconds 10
}
