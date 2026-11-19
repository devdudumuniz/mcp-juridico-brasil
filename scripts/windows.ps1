param(
    [ValidateSet('Env','Setup','Verify','Build','Smoke','Start')]
    [string]$Stage = 'Env',
    [string]$CacheRoot = 'C:\dev',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$repo = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..')).TrimEnd('\')
if ($CacheRoot -notmatch '^[A-Za-z]:[\\/]') {
    throw 'CacheRoot must be an absolute path on a local Windows drive.'
}
$cache = [IO.Path]::GetFullPath($CacheRoot).TrimEnd('\')
if ($cache.Length -le 2) { throw 'CacheRoot must not be a drive root.' }
if ($cache -eq $repo -or $cache.StartsWith($repo + '\', [StringComparison]::OrdinalIgnoreCase)) {
    throw 'CacheRoot must be outside the source checkout.'
}
$identity = 'mcp-juridico-brasil'
$venv = Join-Path $cache "python\venvs\$identity"
$python = Join-Path $venv 'Scripts\python.exe'
$env:PYTHONDONTWRITEBYTECODE = '1'
$env:RAYON_NUM_THREADS = '1'
$env:PYTHONPYCACHEPREFIX = Join-Path $cache "python\pycache\$identity"
$env:MYPY_CACHE_DIR = Join-Path $cache "python\mypy\$identity"
$env:RUFF_CACHE_DIR = Join-Path $cache "python\ruff\$identity"
$env:PRE_COMMIT_HOME = Join-Path $cache 'pre-commit'
$env:PIP_CACHE_DIR = Join-Path $cache 'python\pip'
$env:XDG_CACHE_HOME = Join-Path $cache "python\xdg\$identity"
$env:TEMP = Join-Path $cache "temp\$identity"
$env:TMP = $env:TEMP
$pytestCache = Join-Path $cache "python\pytest\$identity"
$artifacts = Join-Path $cache "artifacts\$identity"
if ($DryRun -or $Stage -eq 'Env') {
    [ordered]@{ Stage=$Stage; Source=$repo; Venv=$venv; Mypy=$env:MYPY_CACHE_DIR;
        Ruff=$env:RUFF_CACHE_DIR; Pytest=$pytestCache; Artifacts=$artifacts;
        Temp=$env:TEMP; DryRun=[bool]$DryRun } | ConvertTo-Json
    return
}
foreach ($path in @($env:TEMP, $env:MYPY_CACHE_DIR, $env:RUFF_CACHE_DIR, $pytestCache, $artifacts)) {
    [IO.Directory]::CreateDirectory($path) | Out-Null
}
try { [Diagnostics.Process]::GetCurrentProcess().PriorityClass = 'BelowNormal' } catch { }

function Invoke-Python {
    & $python @args
    if ($LASTEXITCODE -ne 0) { throw "Python command failed with exit $LASTEXITCODE." }
}

function Assert-QualifiedPython {
    Invoke-Python -c "import sys, platform; assert sys.implementation.name == 'cpython' and sys.version_info[:2] == (3, 13) and sys.platform == 'win32' and platform.machine().upper() == 'AMD64', 'This lock is qualified only for Windows AMD64 CPython 3.13'; print('QUALIFIED_PYTHON=' + platform.python_version())"
}

Push-Location -LiteralPath $repo
try {
    if ($Stage -eq 'Setup') {
        if (!(Test-Path -LiteralPath $python)) {
            & python -m venv $venv
            if ($LASTEXITCODE -ne 0) { throw 'Unable to create the external virtual environment.' }
        }
        Assert-QualifiedPython
        Invoke-Python -m pip install --requirement (Join-Path $repo 'requirements\windows-py313.lock')
        Invoke-Python -m pip install --no-deps --no-build-isolation -e $repo
        Invoke-Python scripts/check_windows_lock.py
        Invoke-Python -m pip check
        return
    }
    if (!(Test-Path -LiteralPath $python)) { throw 'Run the Setup stage first.' }
    Assert-QualifiedPython
    Invoke-Python scripts/check_windows_lock.py
    switch ($Stage) {
        'Verify' {
            Invoke-Python scripts/check_release_metadata.py
            Invoke-Python -m ruff check src tests
            Invoke-Python -m ruff format --check src tests
            Invoke-Python -m mypy src
            Invoke-Python -m pytest -o "cache_dir=$pytestCache" -q tests
        }
        'Build' { Invoke-Python -m build --no-isolation --outdir $artifacts }
        'Smoke' { Invoke-Python scripts/offline_smoke.py }
        'Start' { Invoke-Python -m mcp_juridico_brasil.server }
    }
} finally { Pop-Location }
