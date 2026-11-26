param([ValidateSet('all', 'unit', 'smoke', 'full', 'soak')] [string] $Suite = 'all', [switch] $Visual)
. (Join-Path $PSScriptRoot 'common.ps1')
. (Join-Path $PSScriptRoot 'python.ps1')
$qa = Get-BuildDirectory 'phase-8b/qa'
Invoke-ProjectImport
$log = Join-Path $qa "test-$Suite.log"
if ($Suite -eq 'soak') {
    Invoke-Godot -EngineArgs @('--headless', '--log-file', $log, '--script', 'res://tests/soak.gd')
    $marker = '^SOAK .*failed=0$'
} else {
    Invoke-Godot -EngineArgs @('--headless', '--log-file', $log, '--script', 'res://tests/run_tests.gd', '--', "--suite=$Suite")
    $marker = '^RESULT .*failed=0$'
}
if ((Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $log -Pattern $marker)) {
    throw "Test run did not complete cleanly. See $log"
}
if ($Suite -eq 'all') {
    & (Join-Path $PSScriptRoot 'TestPhase3.ps1')
    $raceLog = Join-Path $qa 'profile-contention.log'
    Invoke-Godot -EngineArgs @('--headless','--log-file',$raceLog,'--script','res://tests/profile_contention.gd')
    if ((Select-String -LiteralPath $raceLog -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $raceLog -Pattern '^PROFILE CONTENTION .*passed=true$')) { throw "Cross-process profile check failed. See $raceLog" }
    $routesLog = Join-Path $qa 'mode-routes.log'
    Invoke-Godot -EngineArgs @('--headless','--log-file',$routesLog,'--script','res://tests/mode_routes.gd')
    if ((Select-String -LiteralPath $routesLog -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $routesLog -Pattern '^MODE ROUTES routes=18 failed=0$')) { throw "Route test failed. See $routesLog" }
    $economyLog = Join-Path $qa 'economy-sim.log'
    Invoke-Godot -EngineArgs @('--headless','--log-file',$economyLog,'--script','res://tests/economy_sim.gd')
    if ((Select-String -LiteralPath $economyLog -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $economyLog -Pattern '^ECONOMY source=SENTETIK scenarios=6 checkpoints=36')) { throw "Economy simulation failed. See $economyLog" }
    $adEconomy = Join-Path $qa 'ad-economy.log'
    Invoke-Godot -EngineArgs @('--headless','--quit-after','10','--log-file',$adEconomy,'--script','res://tests/ad_economy.gd')
    if ((Select-String -LiteralPath $adEconomy -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $adEconomy -Pattern '^AD ECONOMY scenarios=7 passed=true$')) { throw "Ad economy comparison failed. See $adEconomy" }
    foreach ($entry in @('phase_eight_ads','premium_suite')) {
        $extraLog = Join-Path $qa ($entry + '.log')
        Invoke-Godot -EngineArgs @('--headless','--log-file',$extraLog,'--script',("res://tests/" + $entry + '.gd'))
        if ((Select-String -LiteralPath $extraLog -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $extraLog -Pattern 'failed=0')) { throw "Test failed. See $extraLog" }
    }
    Invoke-ProjectPython -Modules @('cryptography') -PythonArgs @((Join-Path $ProjectRoot 'tests/store_integration.py'),'--godot',$EnginePath)
    Invoke-ProjectPython -Modules @('PIL','fontTools') -PythonArgs @('-m','unittest','discover','-s',(Join-Path $ProjectRoot 'tools/marketing'),'-p','test_*.py')
}
if ($Visual) {
    $viewLog = Join-Path $qa 'render.log'
    Invoke-Godot -EngineArgs @('--rendering-method', 'gl_compatibility', '--resolution', '450x800', '--max-fps', '120', '--gpu-profile', '--profiling', '--log-file', $viewLog, '--script', 'res://tests/render_probe.gd')
    if ((Select-String -LiteralPath $viewLog -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $viewLog -Pattern '^RENDER RESULT failed=0$')) {
        throw "Rendered test failed. See $viewLog"
    }
}
