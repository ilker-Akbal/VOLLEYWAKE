param([int] $Seed = -1, [switch] $Editor, [switch] $Playtest)
. (Join-Path $PSScriptRoot 'common.ps1')
Invoke-ProjectImport
if ($Editor) { Invoke-Godot -EngineArgs @('--editor') }
else {
    $gameArgs = @()
    if ($Seed -ge 0) { $gameArgs += "--seed=$Seed" }
    if ($Playtest) { $gameArgs += '--playtest' }
    if ($gameArgs.Count) { $gameArgs = @('--') + $gameArgs }
    Invoke-Godot -EngineArgs $gameArgs
}
