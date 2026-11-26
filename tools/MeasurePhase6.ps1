param()
. (Join-Path $PSScriptRoot 'common.ps1')
$base = Get-BuildDirectory 'phase-6'
$archive = Join-Path $base 'baseline.zip'
$prior = Join-Path $base 'baseline-project'
if (-not (Test-Path -LiteralPath (Join-Path $prior 'project.godot'))) {
    & git -C $ProjectRoot archive --format=zip "--output=$archive" 84c2788
    if ($LASTEXITCODE) { throw 'Phase 5 baseline unavailable.' }
    Expand-Archive -LiteralPath $archive -DestinationPath $prior
}
foreach ($name in @('benchmark.gd','phase_four_visual.gd','fixed_load.gd')) {
    Copy-Item -LiteralPath (Join-Path "$ProjectRoot/tests" $name) -Destination (Join-Path "$prior/tests" $name) -Force
}
& $EnginePath --headless --path $prior --editor --import
if ($LASTEXITCODE) { throw 'Baseline import failed.' }
foreach ($name in @('before','after')) {
    $project = if ($name -eq 'before') { $prior } else { $ProjectRoot }
    foreach ($probe in @('phase_four_visual','benchmark','fixed_load')) {
        $result = Join-Path $base "qa/$name-$probe-host.json"
        & python "$PSScriptRoot/measure_process.py" $project $probe $result --engine $EnginePath
        if ($LASTEXITCODE) { throw "Probe failed. See $result" }
    }
}

$legacy = (& git -C $ProjectRoot show '84c2788:tests/phase_four_visual.gd') -join "`n"
if ($LASTEXITCODE) { throw 'Original stress fixture unavailable.' }
foreach ($key in @('before','after')) {
    $project = if ($key -eq 'before') { $prior } else { $ProjectRoot }
    $folder = Join-Path $project 'build/phase-6'
    $rawScript = Join-Path $folder 'original-stress.gd'
    $legacy.Replace('build/phase-5','build/phase-6/reference') | Set-Content -LiteralPath $rawScript -Encoding UTF8
    & $EnginePath --path $project --resolution 450x800 --rendering-method gl_compatibility --max-fps 120 --log-file (Join-Path $base "qa/$key-original.log") --script res://build/phase-6/original-stress.gd
    if ($LASTEXITCODE) { throw 'Original stress fixture failed.' }
}
