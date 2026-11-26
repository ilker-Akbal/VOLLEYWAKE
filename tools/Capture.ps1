. (Join-Path $PSScriptRoot 'common.ps1')
. (Join-Path $PSScriptRoot 'python.ps1')
Invoke-ProjectImport
Invoke-ProjectPython -PythonArgs @((Join-Path $PSScriptRoot 'marketing/capture.py'),'--engine',$EnginePath)
