function Invoke-ProjectPython {
    param([string[]] $PythonArgs)
    $runner = Get-Command py.exe -ErrorAction SilentlyContinue
    if ($runner) {
        & $runner.Source -3 -B @PythonArgs
    } else {
        $runner = Get-Command python -ErrorAction Stop
        & $runner.Source -B @PythonArgs
    }
    if ($LASTEXITCODE -ne 0) { throw "Python exited with code $LASTEXITCODE." }
}
