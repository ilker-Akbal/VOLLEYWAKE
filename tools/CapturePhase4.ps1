. (Join-Path $PSScriptRoot 'common.ps1')
Invoke-ProjectImport
$qa = Get-BuildDirectory 'phase-6/qa'
$log = Join-Path $qa 'phase4-render.log'
Invoke-Godot -EngineArgs @('--resolution','450x800','--rendering-method','gl_compatibility','--max-fps','120','--log-file',$log,'--script','res://tests/phase_four_visual.gd')
if ((Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $log -Pattern '^PHASE4 RENDER scenarios=7 failed=0')) { throw "Phase 4 render check failed. See $log" }
