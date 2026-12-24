param([int]$Port=38765)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$mutex=New-Object System.Threading.Mutex($false,("Local\VsKyMusicWidgetAutoStart-"+$Port))
$owns=$false
try {
 $owns=$mutex.WaitOne(0)
 if(-not $owns){return}
 while($true){
  if(Get-Process -Name 'vk-fast','YandexMusic','Yandex Music','yandex-music','Яндекс Музыка' -ErrorAction SilentlyContinue){
   $client=New-Object Net.Sockets.TcpClient
   $occupied=$false
   try {$client.Connect('127.0.0.1',$Port);$occupied=$true}catch{}finally{$client.Dispose()}
   if(-not $occupied){
    try { & (Join-Path $root 'bridge.ps1') -Port $Port } catch { Start-Sleep -Seconds 5 }
   }
  }
  Start-Sleep -Seconds 3
 }
} finally {
 if($owns){$mutex.ReleaseMutex()}
 $mutex.Dispose()
}
