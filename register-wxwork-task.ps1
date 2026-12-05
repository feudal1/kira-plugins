# 注册微信客服桥（wxwork_bridge）登录自启任务。
# Usage:
#   powershell -ExecutionPolicy Bypass -File register-wxwork-task.ps1
#   powershell -ExecutionPolicy Bypass -File register-wxwork-task.ps1 -Test
#   powershell -ExecutionPolicy Bypass -File register-wxwork-task.ps1 -Unregister
param(
  [switch]$Test,
  [switch]$Unregister
)
$ErrorActionPreference = 'Stop'
$taskName = '微信客服桥-开机启动'
$ps1 = Join-Path $PSScriptRoot 'wxwork_boot.ps1'

if ($Unregister) {
  Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
  Write-Output "unregistered '$taskName'"
  exit 0
}

$user = "$env:USERDOMAIN\$env:USERNAME"
# conhost --headless：留在交互会话里（截屏需要桌面）但不占控制台窗口。
$action = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\conhost.exe" `
  -Argument "--headless `"$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe`" -NoProfile -ExecutionPolicy Bypass -File `"$ps1`""
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $user
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null
Write-Output "registered '$taskName' (at logon, user $user)"

if ($Test) {
  Start-ScheduledTask -TaskName $taskName
  Write-Output "test run dispatched; check E:\code\python-tools\wxwork_bridge.log"
}
