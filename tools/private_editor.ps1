# Keep Godot's SDK selection local to this project. Other editors keep their settings.
function Get-AndroidExportEditor {
    param([string] $SdkPath)
    $localEditor = Get-BuildDirectory 'phase-6/export-editor'
    $data = Join-Path $localEditor 'editor_data'
    $sharedData = Join-Path $env:APPDATA 'Godot'
    $templateVersion = '4.7.2.stable'
    $destTemplates = Join-Path $data "export_templates/$templateVersion"
    $null = New-Item -ItemType Directory -Force -Path $destTemplates
    $null = New-Item -ItemType File -Force -Path (Join-Path $localEditor '_sc_')
    $sources = @($EnginePath, $EnginePath.Replace('_console.exe','.exe'))
    foreach ($bin in $sources) {
        $to = Join-Path $localEditor (Split-Path $bin -Leaf)
        if (-not (Test-Path $to) -or (Get-Item $to).LastWriteTimeUtc -ne (Get-Item $bin).LastWriteTimeUtc) {
            Copy-Item -LiteralPath $bin -Destination $to -Force
        }
    }
    foreach ($name in @('android_debug.apk','android_release.apk')) {
        $from = Join-Path $sharedData "export_templates/$templateVersion/$name"
        $to = Join-Path $destTemplates $name
        $shaderTool = Join-Path $PSScriptRoot 'admob/canvas_template.py'
        $stamp = "$to.glsl.sha256"
        $inputHash = (Get-FileHash -LiteralPath $from).Hash + (Get-FileHash -LiteralPath $shaderTool).Hash
        if (-not (Test-Path $to) -or -not (Test-Path $stamp) -or (Get-Content -LiteralPath $stamp) -ne $inputHash) {
            Invoke-ProjectPython @($shaderTool,$from,$to)
            Set-Content -LiteralPath $stamp -Value $inputHash
        }
    }
    $settings = @('[gd_resource type="EditorSettings" format=3]', '', '[resource]')
    $userSettings = Join-Path $sharedData 'editor_settings-4.7.tres'
    if (Test-Path -LiteralPath $userSettings) {
        $settings += Get-Content -Encoding UTF8 -LiteralPath $userSettings | Where-Object { $_ -match '^export/android/(debug_keystore|debug_keystore_user|debug_keystore_pass|java_sdk_path) = ' }
    }
    $settings += 'export/android/android_sdk_path = "' + $SdkPath.Replace('\','/') + '"'
    $settings | Set-Content -Encoding UTF8 -LiteralPath (Join-Path $data 'editor_settings-4.7.tres')
    return (Join-Path $localEditor (Split-Path $EnginePath -Leaf))
}
