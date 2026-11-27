. (Join-Path $PSScriptRoot 'common.ps1')
. (Join-Path $PSScriptRoot 'python.ps1')
Invoke-ProjectImport
Invoke-ProjectPython -PythonArgs @((Join-Path $PSScriptRoot 'marketing/capture.py'),'--engine',$EnginePath)
$galleryLog = Join-Path (Get-BuildDirectory 'phase-10/0.10.1/qa') 'combat_gallery.log'
Invoke-Godot -EngineArgs @('--rendering-method','gl_compatibility','--resolution','450x800','--log-file',$galleryLog,'--script','res://tests/combat_gallery.gd')
if ((Select-String -LiteralPath $galleryLog -Pattern 'SCRIPT ERROR|^ERROR:') -or -not (Select-String -LiteralPath $galleryLog -Pattern 'SCENE captures complete')) { throw "Combat gallery failed. See $galleryLog" }
