$ErrorActionPreference='Stop'
# Dot-source only function definitions; the production listener is not started.
$source=Get-Content -LiteralPath (Join-Path (Split-Path $PSScriptRoot) 'bridge.ps1') -Raw
$definitions=$source.Substring(0,$source.IndexOf('$listener=New-Object Net.HttpListener'))
. ([ScriptBlock]::Create($definitions)) -DemoOnly
function Assert-Near($actual,$expected){if([Math]::Abs($actual-$expected) -gt .001){throw "$actual != $expected"}}
$now=[DateTimeOffset]::Parse('2026-12-25T13:00:00Z')
Assert-Near (Resolve-Timeline 10 180 $now.AddSeconds(-4) 1 $now) 14
Assert-Near (Resolve-Timeline 10 180 $now.AddSeconds(-100) 1 $now) 10
Assert-Near (Resolve-Timeline 179 180 $now.AddSeconds(-4) 1 $now) 180
Assert-Near (Resolve-Timeline 10 180 $now.AddSeconds(4) 1 $now) 10
Assert-Near (Resolve-Timeline 10 180 $now.AddSeconds(-4) $null $now) 14
$w=@{source='yandex';id='windows-id';title='Test';artist='Artist';position=0;positionRaw=0;duration=180}
$p=@{playing=$true;title='Test';artist='Artist';position=45;positionRaw=45;duration=180}
$r=Prefer-PulsePosition $w $p
Assert-Near $r.position 45
if($r.positionProvider -ne 'pulse' -or $r.id -ne 'windows-id'){throw 'Incorrect provider or track identity'}
$w.position=0;$w.positionRaw=0;$p.title='Different'
Assert-Near (Prefer-PulsePosition $w $p).position 0
$p.title='Test';$p.duration=220
Assert-Near (Prefer-PulsePosition $w $p).position 0
'Bridge timeline tests passed'
