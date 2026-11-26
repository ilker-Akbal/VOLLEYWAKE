$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'python.ps1')
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Invoke-ProjectPython -Modules @('cryptography') -PythonArgs @('-m', 'unittest', 'discover', '-s', (Join-Path $repo 'tests'), '-p', 'test_*.py', '-v')
