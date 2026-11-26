function Invoke-ProjectPython {
    param([string[]] $PythonArgs, [string[]] $Modules)
    if ($Modules) {
        $probe = 'import importlib.util,sys;sys.exit(not all(importlib.util.find_spec(x) for x in sys.argv[1:]))'
        foreach ($name in @('python','py.exe')) {
            $candidate = Get-Command $name -ErrorAction SilentlyContinue
            if (-not $candidate) { continue }
            $version = @()
            if ($name -eq 'py.exe') { $version = @('-3') }
            & $candidate.Source @version -c $probe @Modules
            if ($LASTEXITCODE -ne 0) { continue }
            & $candidate.Source @version -B @PythonArgs
            if ($LASTEXITCODE -ne 0) { throw "Python exited with code $LASTEXITCODE." }
            return
        }
        throw "Python requires installed modules: $($Modules -join ', ')."
    }
    $runner = Get-Command py.exe -ErrorAction SilentlyContinue
    if ($runner) {
        & $runner.Source -3 -B @PythonArgs
    } else {
        $runner = Get-Command python -ErrorAction Stop
        & $runner.Source -B @PythonArgs
    }
    if ($LASTEXITCODE -ne 0) { throw "Python exited with code $LASTEXITCODE." }
}
