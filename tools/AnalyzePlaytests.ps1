param(
    [string] $InputDir = (Join-Path $PSScriptRoot '../playtest-data'),
    [string] $OutputDir = (Join-Path $PSScriptRoot '../build/phase-6/playtest-analysis'),
    [ValidateSet('Human','QA','Synthetic','Unclassified')] [string] $Cohort = 'Human',
    [string] $GameVersion,
    [ValidateSet('Campaign','Classic','Endless','Boss_Rush','Challenges','Unknown')] [string] $Mode,
    [string] $Targets
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'python.ps1')
$argsList = @((Join-Path $PSScriptRoot 'playtests/analyze.py'), '--input', $InputDir, '--output', $OutputDir, '--source', $Cohort.ToLowerInvariant())
if ($GameVersion) { $argsList += @('--version', $GameVersion) }
if ($Mode) { $argsList += @('--mode', $Mode.ToLowerInvariant()) }
if ($Targets) { $argsList += @('--targets', $Targets) }
Invoke-ProjectPython -PythonArgs $argsList
