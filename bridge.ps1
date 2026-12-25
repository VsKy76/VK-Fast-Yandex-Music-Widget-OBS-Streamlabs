param([int]$Port=38765,[switch]$DemoOnly)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$utf8=New-Object System.Text.UTF8Encoding($false)
$script:manager=$null;$script:coverCache=@{};$script:mediaError=''
if(-not $DemoOnly){
 try {
 Add-Type -AssemblyName System.Runtime.WindowsRuntime
 [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager,Windows.Media.Control,ContentType=WindowsRuntime] | Out-Null
 [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties,Windows.Media.Control,ContentType=WindowsRuntime] | Out-Null
 [Windows.Storage.Streams.IRandomAccessStreamWithContentType,Windows.Storage.Streams,ContentType=WindowsRuntime] | Out-Null
 [Windows.Storage.Streams.IRandomAccessStream,Windows.Storage.Streams,ContentType=WindowsRuntime] | Out-Null
 $script:asTask=[System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {$_.Name -eq 'AsTask' -and $_.IsGenericMethodDefinition -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation'+[char]96+'1'} | Select-Object -First 1
 $script:asStream=[System.IO.WindowsRuntimeStreamExtensions].GetMethods()|Where-Object {$_.Name -eq 'AsStream' -and $_.GetParameters().Count -eq 1}|Select-Object -First 1
 } catch {$script:mediaError=$_.Exception.Message}
}
function Wait-Media($op,$type) {
 $task=$script:asTask.MakeGenericMethod($type).Invoke($null,@($op))
 if(-not $task.Wait(2000)){throw 'Media API timeout'}
 $task.GetAwaiter().GetResult()
}
function NoTrack { @{playing=$false;title='';artist='';position=0;duration=0;cover='';source='';id=''} }
function Get-Art($p,$key) {
 if($script:coverCache.ContainsKey($key)){return $script:coverCache[$key]}
 if(-not $p.Thumbnail){return ''}
 $stream=$null;$ms=$null
 try{
  $raw=Wait-Media ($p.Thumbnail.OpenReadAsync()) ([Windows.Storage.Streams.IRandomAccessStreamWithContentType])
  $stream=$script:asStream.Invoke($null,@($raw))
  if($stream.Length -gt 3000000){return ''}
  $ms=New-Object IO.MemoryStream;$stream.CopyTo($ms);$bytes=$ms.ToArray()
  if($bytes.Length -lt 4){return ''}
  $mime=if($bytes[0] -eq 137 -and $bytes[1] -eq 80){'image/png'}elseif($bytes[0] -eq 255 -and $bytes[1] -eq 216){'image/jpeg'}elseif($bytes[0] -eq 82 -and $bytes[8] -eq 87){'image/webp'}else{'image/jpeg'}
  $value='data:'+$mime+';base64,'+[Convert]::ToBase64String($bytes)
  if($script:coverCache.Count -gt 12){$script:coverCache.Clear()}
  $script:coverCache[$key]=$value
  return $value
 }catch {return ''}finally{if($stream){$stream.Dispose()};if($ms){$ms.Dispose()}}
}
# The WinRT Position is a snapshot, not a continuously running stopwatch.
function Resolve-Timeline([double]$raw,[double]$duration,$updated,$rate,[DateTimeOffset]$now) {
 $raw=[Math]::Max(0,$raw)
 $position=$raw
 try {
  if($null -eq $rate){$rate=1.0}else{$rate=[double]$rate}
  if($rate -gt 0 -and $rate -le 4 -and $null -ne $updated){
   $age=($now-[DateTimeOffset]$updated).TotalSeconds
   # Only extrapolate a valid, recent timestamp; the browser handles stale samples.
   if($age -ge 0 -and $age -le 30){$position=$raw+$age*$rate}
  }
 }catch{}
 if($duration -gt 0){$position=[Math]::Min($duration,$position)}
 return [Math]::Max(0,$position)
}
function Same-TrackTitle($a,$b) {
 if(-not $a -or -not $b){return $false}
 return ([string]$a).Trim() -ieq ([string]$b).Trim()
}
function Prefer-PulsePosition($windows,$pulse) {
 if($windows.source -eq 'yandex' -and $pulse -and $pulse.playing -and (Same-TrackTitle $windows.title $pulse.title)){
  # Never splice two different songs/artists. Titles are sometimes equal across
  # edits, so require matching artist (if provided) and a compatible duration.
  $artistsMatch=(-not $windows.artist -or -not $pulse.artist -or (([string]$windows.artist).Trim() -ieq ([string]$pulse.artist).Trim()))
  $durationMatch=($windows.duration -le 0 -or $pulse.duration -le 0 -or [Math]::Abs($windows.duration-$pulse.duration) -le 3)
  if($artistsMatch -and $durationMatch){
   $windows.position=$pulse.position
   $windows.positionRaw=$pulse.positionRaw
   $windows.positionProvider='pulse'
   if($windows.duration -le 0){$windows.duration=$pulse.duration}
  }
 }
 return $windows
}

function Get-WindowsTracks($source) {
 if(-not $script:asTask){return}
 try{
 if(-not $script:manager){$script:manager=Wait-Media ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager]::RequestAsync()) ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager])}
 $sessions=$script:manager.GetSessions()
 foreach($s in $sessions){
  $app=$s.SourceAppUserModelId
  $kind=if($app -match '(?i)vk[-_. ]?fast|vkn(\.exe)?'){'vk'}elseif($app -match '(?i)yandex(?:[ ._-]desktop)?[ ._-]?music|music[ ._-]?yandex|яндекс[ ._-]?музыка'){'yandex'}else{continue}
  if($source -ne 'auto' -and $source -ne $kind){continue}
  try {
   $info=$s.GetPlaybackInfo()
   $playing=[string]$info.PlaybackStatus -eq 'Playing'
   if(-not $playing){continue}
   $p=Wait-Media ($s.TryGetMediaPropertiesAsync()) ([Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties])
   if(-not $p.Title){continue}
   $t=$s.GetTimelineProperties()
   $start=$t.StartTime.TotalSeconds;$duration=[Math]::Max(0,$t.EndTime.TotalSeconds-$start)
   $rawPosition=[Math]::Max(0,$t.Position.TotalSeconds-$start)
   $position=Resolve-Timeline $rawPosition $duration $t.LastUpdatedTime $info.PlaybackRate ([DateTimeOffset]::UtcNow)
   $id="$app|$($p.Title)|$($p.Artist)|$($p.AlbumTitle)"
   @{playing=$true;source=$kind;id=$id;title=$p.Title;artist=$p.Artist;position=$position;positionRaw=$rawPosition;positionProvider='windows';duration=$duration;cover=(Get-Art $p $id)}
  }catch{$script:mediaError=$_.Exception.Message}
 }
 }catch{$script:mediaError=$_.Exception.Message;$script:manager=$null}
}
function Get-Pulse {
 try{
  $d=Invoke-RestMethod -Uri 'http://127.0.0.1:2007/get_track' -TimeoutSec 1
  if(-not $d.track -or $d.status -ne 'playing'){return}
  $cover=''
  if($d.track.coverUri){$u=([string]$d.track.coverUri).Replace('%%','300x300');if($u -notmatch '^https?://'){$u='https://'+$u};if($u -match '^https://'){$cover=$u}}
  @{playing=$true;source='yandex';id="ym|$($d.track.realId)";title=$d.track.title;artist=($d.track.artists.name -join ', ');position=[double]$d.progress.position;positionRaw=[double]$d.progress.position;positionProvider='pulse';duration=([double]$d.track.durationMs/1000);cover=$cover}
 }catch{}
}
function Get-Track($source) {
 if($source -notin @('auto','vk','yandex')){$source='auto'}
 if($DemoOnly){return NoTrack}
 $tracks=@(Get-WindowsTracks $source)
 if($tracks.Count -gt 0){
  $track=$tracks[0]
  if($track.source -eq 'yandex'){$pulse=Get-Pulse;return (Prefer-PulsePosition $track $pulse)}
  return $track
 }
 if($source -ne 'vk'){$p=Get-Pulse;if($p){return $p}}
 return NoTrack
}
$listener=New-Object Net.HttpListener
$listener.Prefixes.Add("http://127.0.0.1:$Port/")
$listener.Start()
Write-Host "VsKy Music Widget: http://127.0.0.1:$Port/"
$assets=@{'/'='index.html';'/index.html'='index.html';'/overlay.html'='overlay.html';'/style.css'='style.css';'/overlay.js'='overlay.js';'/preview.js'='preview.js';'/art.svg'='art.svg'}
$types=@{'.html'='text/html; charset=utf-8';'.js'='application/javascript; charset=utf-8';'.css'='text/css; charset=utf-8';'.svg'='image/svg+xml'}
$cache=@{}
try{
 while($listener.IsListening){
  $context=$listener.GetContext();$res=$context.Response
  try{
   $req=$context.Request;$path=$req.Url.AbsolutePath
   $res.Headers['Cache-Control']='no-store'
   $res.Headers['X-Content-Type-Options']='nosniff'
   if($req.HttpMethod -ne 'GET'){$res.StatusCode=405;$bytes=$utf8.GetBytes('GET only')}
   elseif($path -eq '/api/track'){
    $source=[string]$req.QueryString['source'];if($source -notin @('auto','vk','yandex')){$source='auto'}
    $now=[DateTime]::UtcNow
    if(-not $cache.ContainsKey($source) -or ($now-$cache[$source].at).TotalMilliseconds -gt 650){$cache[$source]=@{at=$now;data=(Get-Track $source)}}
    $res.ContentType='application/json; charset=utf-8'
    $bytes=$utf8.GetBytes(($cache[$source].data | ConvertTo-Json -Compress -Depth 5))
   }elseif($path -eq '/api/health'){
    $res.ContentType='application/json; charset=utf-8';$bytes=$utf8.GetBytes((@{ok=$true;demoOnly=[bool]$DemoOnly;mediaError=$script:mediaError}|ConvertTo-Json -Compress))
   }elseif($assets.ContainsKey($path)){
    $file=Join-Path $root $assets[$path];$res.ContentType=$types[[IO.Path]::GetExtension($file)];$bytes=[IO.File]::ReadAllBytes($file)
   }else{$res.StatusCode=404;$bytes=$utf8.GetBytes('Not found')}
   $res.ContentLength64=$bytes.Length;$res.OutputStream.Write($bytes,0,$bytes.Length)
  }catch{try{$res.StatusCode=500}catch{}}finally{$res.Close()}
 }
}finally{$listener.Close()}
