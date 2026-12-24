$ErrorActionPreference='Stop'
$name='VsKy Music Widget AutoStart'
$task=Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
if($task){
 if($task.State -eq 'Running'){Stop-ScheduledTask -TaskName $name}
 Unregister-ScheduledTask -TaskName $name -Confirm:$false
}
Write-Host 'Auto-start disabled. Start.cmd still works manually.'
