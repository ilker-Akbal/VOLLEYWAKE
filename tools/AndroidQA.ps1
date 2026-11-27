param(
    [string] $Serial,
    [string] $Apk,
    [string] $AdbPath,
    [string] $BuildTools,
    [switch] $Performance, [switch] $Verify, [switch] $Install, [switch] $Launch, [switch] $Collect, [switch] $ListSessions,
    [string[]] $ApprovedSession,
    [ValidateSet('Unclassified','QA','Synthetic','Human')] [string] $Source = 'Unclassified',
    [ValidateSet('Unknown','Assisted','Unassisted')] [string] $Assistance = 'Unknown',
    [ValidateRange(0,86400)] [int] $DurationSeconds = 0,
    [ValidateRange(1,3600)] [int] $IntervalSeconds = 10,
    [string] $DataDir = (Join-Path $PSScriptRoot '../playtest-data'),
    [string] $OutputDir = (Join-Path $PSScriptRoot '../build/phase-10/0.10.1/qa/android')
)
$ErrorActionPreference = 'Stop'
if (-not $Apk) {
    $current = Join-Path $PSScriptRoot '../build/phase-10/0.10.1/android/VOLLEYWAKE-research-debug.apk'
    $Apk = if (Test-Path -LiteralPath $current -PathType Leaf) { $current } else { Join-Path $PSScriptRoot '../Android/VOLLEYWAKE-research-debug.apk' }
}
. (Join-Path $PSScriptRoot 'python.ps1')
$opts = @((Join-Path $PSScriptRoot 'android_qa.py'), '--apk', $Apk, '--data', $DataDir, '--output', $OutputDir,
          '--source', $Source.ToLowerInvariant(), '--assistance', $Assistance.ToLowerInvariant(),
          '--duration', "$DurationSeconds", '--interval', "$IntervalSeconds")
if ($Serial) { $opts += @('--serial', $Serial) }
if ($AdbPath) { $opts += @('--adb', $AdbPath) }
if ($BuildTools) { $opts += @('--build-tools', $BuildTools) }
if ($Verify) { $opts += '--verify' }
if ($Install) { $opts += '--install' }
if ($Launch) { $opts += '--launch' }
if ($Performance) { $opts += '--performance' }
if ($Collect) { $opts += '--collect' }
if ($ListSessions) { $opts += '--list' }
foreach ($name in $ApprovedSession) { $opts += @('--approved', $name) }
Invoke-ProjectPython -PythonArgs $opts
