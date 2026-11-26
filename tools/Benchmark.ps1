param([switch] $ReplayAudit)
. (Join-Path $PSScriptRoot 'common.ps1')
Invoke-ProjectImport
$qa = Get-BuildDirectory 'phase-6/qa'
if ($ReplayAudit) {
    $audit = Join-Path $qa 'replay-audit.log'
    Invoke-Godot -EngineArgs @('--resolution', '450x800', '--max-fps', '120', '--log-file', $audit, '--script', 'res://tests/replay_audit.gd')
    if ((Select-String -LiteralPath $audit -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $audit -Pattern '^REPLAY AUDIT .*failed=0')) {
        throw "Replay audit did not finish cleanly. See $audit"
    }
    Write-Output (Join-Path $qa 'replay-audit.json')
    return
}
$log = Join-Path $qa 'benchmark.log'
Invoke-Godot -EngineArgs @('--resolution', '450x800', '--max-fps', '120', '--rendering-method', 'gl_compatibility',
    '--profiling', '--log-file', $log, '--script', 'res://tests/benchmark.gd')
if ((Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $log -Pattern '^BENCHMARK RESULT scenarios=7 failed=0')) {
    throw "Benchmark did not finish cleanly. See $log"
}
Write-Output (Join-Path $qa 'benchmark.json')
