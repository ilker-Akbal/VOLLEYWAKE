$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
. (Join-Path $PSScriptRoot 'python.ps1')
$folder = Get-BuildDirectory 'phase-10/0.10.1/distribution'
$licenseFile = Join-Path $folder 'Godot-LICENSES.txt'
Invoke-Godot -EngineArgs @('--headless','--script','res://tools/write_licenses.gd','--',$licenseFile)
if (-not (Select-String -LiteralPath $licenseFile -Pattern 'Permission is hereby granted')) { throw 'Godot license data missing.' }
Invoke-ProjectPython -PythonArgs @((Join-Path $PSScriptRoot 'package_playtest.py'), '--root', $ProjectRoot, '--output', $folder)
