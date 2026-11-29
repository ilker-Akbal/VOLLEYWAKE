param([ValidateSet('all','unit','smoke','full','soak')] [string] $Suite = 'all', [switch] $Visual)
. (Join-Path $PSScriptRoot 'common.ps1')
. (Join-Path $PSScriptRoot 'python.ps1')
$qa = Get-BuildDirectory 'release/1.0.0-build14/qa'
Invoke-ProjectImport
$entries = switch ($Suite) {
    'unit' { 'station_suite'; 'enemy_ai'; 'phase_ten' }
    'smoke' { 'station_suite'; 'store_flow' }
    'soak' { 'campaign_routes'; 'ladder_soak'; 'combat_memory' }
    default { 'prelaunch_acceptance'; 'device_regressions'; 'release_languages'; 'station_suite'; 'enemy_ai'; 'phase_ten'; 'phase_ten_profile'; 'campaign_routes'; 'ladder_soak'; 'combat_memory'; 'premium_suite'; 'store_flow'; 'phase_eight_ads'; 'profile_contention' }
}
foreach ($entry in $entries) {
    $log = Join-Path $qa ($entry + '.log')
    Invoke-Godot -EngineArgs @('--headless','--log-file',$log,'--script',("res://tests/" + $entry + '.gd'))
    if ((Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $log -Pattern 'failed=0|passed=true')) { throw "Station regression failed. See $log" }
}
if ($Suite -in @('all','full')) {
    & (Join-Path $PSScriptRoot 'TestPhase3.ps1')
    Invoke-ProjectPython -Modules @('PIL','fontTools') -PythonArgs @('-m','unittest','discover','-s',(Join-Path $ProjectRoot 'tools/marketing'),'-p','test_*.py')
}
if ($Visual) {
    & (Join-Path $PSScriptRoot 'Benchmark.ps1') -CrowdOnly
    $log = Join-Path $qa 'station-render.log'
    Invoke-Godot -EngineArgs @('--rendering-method','gl_compatibility','--resolution','450x800','--log-file',$log,'--script','res://tests/station_render.gd')
    if (-not (Select-String -LiteralPath $log -Pattern '^RENDER MATRIX cases=9 failed=0') -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:')) { throw "Render matrix failed. See $log" }
}
