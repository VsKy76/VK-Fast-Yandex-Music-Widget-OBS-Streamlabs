$ErrorActionPreference='Stop'
$name='VsKy Music Widget AutoStart'
$exe=Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$script=Join-Path $PSScriptRoot 'AutoStart.ps1'
if(-not (Test-Path -LiteralPath $script)){throw 'AutoStart.ps1 not found'}
$user=[Security.Principal.WindowsIdentity]::GetCurrent().Name
$action=New-ScheduledTaskAction -Execute $exe -Argument ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "'+$script+'"') -WorkingDirectory $PSScriptRoot
$trigger=New-ScheduledTaskTrigger -AtLogOn -User $user
$principal=New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$settings=New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -StartWhenAvailable
$prior=Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
if($prior -and $prior.State -eq 'Running'){Stop-ScheduledTask -TaskName $name}
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'Starts the local OBS music widget when VK Fast or Yandex Music opens.' -Force | Out-Null
Start-ScheduledTask -TaskName $name
Write-Host 'Auto-start enabled. Launch VK Fast or Yandex Music to start the widget.'
