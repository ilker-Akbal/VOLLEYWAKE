param([switch] $ReplayAudit, [switch] $CrowdOnly)
. (Join-Path $PSScriptRoot 'common.ps1')
Invoke-ProjectImport
$qa = Get-BuildDirectory 'phase-10/0.10.1/qa'
$crowd = Join-Path $qa 'enemy-crowd.log'
Invoke-Godot -EngineArgs @('--resolution','450x800','--rendering-method','gl_compatibility','--log-file',$crowd,'--script','res://tests/enemy_crowd.gd')
if ((Select-String -LiteralPath $crowd -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $crowd -Pattern 'ENEMY CROWD cases=4 failed=0')) { throw "Crowd benchmark failed. See $crowd" }
if ($CrowdOnly) { return }
$log = Join-Path $qa 'station-render.log'
Invoke-Godot -EngineArgs @('--resolution','450x800','--rendering-method','gl_compatibility','--log-file',$log,'--script','res://tests/station_render.gd')
if ((Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $log -Pattern '^RENDER MATRIX cases=9 failed=0')) { throw "Station replay and timing check failed. See $log" }
Write-Output (Join-Path $qa 'render-matrix.json')
