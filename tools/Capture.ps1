param(
    [ValidateSet('all','perfect','large','chain','synergy','boss','dense')] [string] $Scene = 'all',
    [int] $Seed = 72, [string] $Powers = '',
    [ValidateSet('seed','architect','warden')] [string] $Boss = 'seed',
    [ValidateSet('tr','en')] [string] $Language = 'tr', [switch] $HideHud, [switch] $Live
)
. (Join-Path $PSScriptRoot 'common.ps1')
if ($Live -and $Scene -eq 'all') { throw 'Choose a single scene for live play.' }
Invoke-ProjectImport
$folder = Get-BuildDirectory 'phase-6/captures'
$arguments = @('--resolution', '450x800', '--log-file', (Join-Path $folder 'capture.log'),
    '--script', 'res://tests/capture.gd', '--', "--scene=$Scene", "--seed=$Seed", "--boss=$Boss", "--lang=$Language")
if ($Powers) { $arguments += "--powers=$Powers" }
if ($HideHud) { $arguments += '--hide-hud' }
if ($Live) { $arguments += '--live' }
Invoke-Godot -EngineArgs $arguments
Write-Output $folder
