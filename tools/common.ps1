$ErrorActionPreference = 'Stop'
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$EnginePath = if ($env:VOLLEYWAKE_GODOT) { $env:VOLLEYWAKE_GODOT } else { 'C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe' }
if (-not (Test-Path -LiteralPath $EnginePath -PathType Leaf)) {
    throw "Godot executable missing at $EnginePath"
}

function Invoke-Godot {
    param([string[]] $EngineArgs)
    & $EnginePath --path $ProjectRoot @EngineArgs
    if ($LASTEXITCODE -ne 0) { throw "Godot exited with code $LASTEXITCODE" }
}

function Get-BuildDirectory {
    param([string] $Child)
    $base = Join-Path $ProjectRoot 'build'
    $null = New-Item -ItemType Directory -Path $base -Force
    $ignore = Join-Path $base '.gdignore'
    if (-not (Test-Path -LiteralPath $ignore)) { $null = New-Item -ItemType File -Path $ignore }
    $target = Join-Path $base $Child
    $null = New-Item -ItemType Directory -Path $target -Force
    return $target
}

function Invoke-ProjectImport {
    $importLog = Join-Path (Get-BuildDirectory 'release/1.0.0-build14/qa') 'import.log'
    Invoke-Godot -EngineArgs @('--headless', '--editor', '--import', '--log-file', $importLog)
    if (Select-String -LiteralPath $importLog -Pattern 'SCRIPT ERROR|^ERROR:') { throw "Import failed. See $importLog" }
}
