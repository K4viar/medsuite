[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Repo,
    [Parameter(Mandatory)][string]$Out,
    [string]$Python = 'python',
    [switch]$Suites
)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path -LiteralPath $Repo).Path
$Out = [IO.Path]::GetFullPath($Out)
$reportSources = $PSScriptRoot
function Resolve-Program([string]$Name) { (Get-Command $Name -CommandType Application | Select-Object -First 1).Source }
$pythonExe = Resolve-Program $Python
$bunExe = Resolve-Program 'bun'
$lakeExe = Resolve-Program 'lake'
$leanExe = Resolve-Program 'lean'
$uvExe = Resolve-Program 'uv'
if ((& $bunExe --version) -ne '1.4.5') { throw 'This audit uses Bun 1.4.5.' }
if (Test-Path -LiteralPath $Out) { throw 'Use a new output directory to preserve earlier evidence.' }
if ($Out -eq $Repo -or $Out.StartsWith($Repo + [IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)) { throw 'Place audit evidence outside the source checkout.' }
[void][IO.Directory]::CreateDirectory($Out)
$build = Join-Path $Out 'lean'
[void][IO.Directory]::CreateDirectory($build)
function Invoke-Check([string]$Program, [string[]]$ArgList, [string]$Log) {
    & $Program @ArgList > (Join-Path $Out $Log) 2>&1
    if ($LASTEXITCODE -ne 0) {
        Get-Content -LiteralPath (Join-Path $Out $Log) -Tail 12
        throw "Check failed. See $Log."
    }
}
function Get-ScriptPath([string]$Name) { Join-Path $reportSources $Name }
$originalPath = $env:PATH
$originalNative = $env:MEDCALC_LEAN_BIN
$originalBytecode = $env:PYTHONDONTWRITEBYTECODE
Push-Location -LiteralPath $Repo
try {
    $revision = git rev-parse HEAD
    $changes = @(git status --short --untracked-files=no)
    @($revision) + $changes | Set-Content -LiteralPath (Join-Path $Out 'revision.txt')
    $env:PYTHONDONTWRITEBYTECODE='1'
    $dirs = $originalPath -split [IO.Path]::PathSeparator | Where-Object { $_ -and $_ -notmatch '[\\/]Microsoft[\\/]WindowsApps[\\/]?$' }
    $env:PATH = (@((Split-Path $pythonExe),(Split-Path $bunExe),(Split-Path $lakeExe)) + $dirs) -join [IO.Path]::PathSeparator
    git ls-files formal/medcalc-lean | ForEach-Object {
        $dest = Join-Path $build $_.Substring('formal/medcalc-lean/'.Length)
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dest))
        Copy-Item -LiteralPath $_ -Destination $dest
    }
    Push-Location -LiteralPath $build
    try {
        if ((& $leanExe --version) -notmatch 'version 4\.36\.0[, ]') { throw 'Select the project Lean 4.36.0 toolchain.' }
        Invoke-Check $lakeExe @('build','medcalc_native','medcalc_check_axioms') 'lean-build.log'
        Invoke-Check $lakeExe @('exe','medcalc_check_axioms',(Join-Path $Out 'calculator-evidence.json')) 'lean-check.log'
        Invoke-Check $lakeExe @('env','lean',(Get-ScriptPath 'Implicit.lean')) 'implicit-proof.log'
    } finally { Pop-Location }
    $env:MEDCALC_LEAN_BIN = Join-Path $build '.lake/build/bin/medcalc_native.exe'
    Invoke-Check $pythonExe @((Get-ScriptPath 'state-models.py'),$Repo,(Join-Path $Out 'StateModels.lean')) 'state-generation.log'
    Invoke-Check $leanExe @((Join-Path $Out 'StateModels.lean')) 'state-models.log'
    Invoke-Check $leanExe @((Get-ScriptPath 'ProtocolModels.lean')) 'protocol-models.log'
    Invoke-Check $leanExe @((Get-ScriptPath 'ApprovalModel.lean')) 'approval-model.log'
    foreach ($log in 'implicit-proof.log','state-models.log','protocol-models.log','approval-model.log') {
        if (Select-String -Quiet -LiteralPath (Join-Path $Out $log) -Pattern 'sorryAx|error:') { throw "Proof failed in $log" }
    }
    Invoke-Check $bunExe @('run','invariants:verify') 'system-verified.log'
    Invoke-Check $bunExe @('test','formal/invariants/audit-order.test.ts') 'audit-order.log'
    Invoke-Check $bunExe @((Get-ScriptPath 'witnesses.ts'),$Repo) 'witnesses.json'
    Invoke-Check $bunExe @((Get-ScriptPath 'boundary-witnesses.ts'),$Repo,$Out,$pythonExe) 'boundary-run.log'
    Invoke-Check $bunExe @((Get-ScriptPath 'storage-checks.ts'),$Repo,$Out) 'storage-checks.json'
    Invoke-Check $bunExe @((Get-ScriptPath 'registries.ts'),$Repo,$Out) 'registries.log'
    Invoke-Check $uvExe @('run','--isolated','--no-project','--with','jsonschema==4.26.0','python',(Get-ScriptPath 'catalog.py'),(Join-Path $Out 'calculator-evidence.json'),$env:MEDCALC_LEAN_BIN,(Join-Path $Out 'catalog-results.json')) 'catalog.log'
    Invoke-Check $pythonExe @((Get-ScriptPath 'inventory.py'),$Repo,$Out) 'coverage.log'
    Invoke-Check $bunExe @('tooling/check-boundaries.mjs') 'boundaries.log'
    Invoke-Check $bunExe @('tooling/check-platform-parity.mjs') 'parity.log'
    Invoke-Check $bunExe @('packages/design-tokens/scripts/generate.ts','--check') 'design-tokens.log'
    if ($Suites) {
        $componentPaths = @('apps/desktop/test/server-manager.test.ts',
        'apps/android/test/clinical-integration.test.ts',
        'apps/android/test/capture-navigation.test.ts',
        'apps/web/test/clinical-form-persistence.test.ts',
        'apps/web/test/clinical-input.property.test.ts',
        'packages/client-runtime/test',
        'packages/shared/test',
        'packages/medcalc-core/test/reference-fixtures.test.ts',
        'packages/server-runtime/test/gpu-scheduler.test.ts',
        'packages/vault-store/bun-test/append.property.test.ts',
        'packages/vault-store/bun-test/delta.test.ts',
        'packages/vault-store/bun-test/snapshot.test.ts')
        Invoke-Check $bunExe (@('test') + $componentPaths) 'component-verified.log'
        Invoke-Check $bunExe @('test','packages/rx-protocols/test','packages/realtime-sync/test','packages/projections/bun-test/longitudinal.test.ts') 'rx-sync.log'
        Push-Location -LiteralPath (Join-Path $Repo 'apps/nemotron')
        try {
            Invoke-Check $uvExe @('run','--isolated','--no-project','--python','3.13.16','--with','websockets==16.0','python','-B','-m','unittest','-q','test_refinement','test_refinement_worker') 'sidecar-verified.log'
        } finally { Pop-Location }
    }
    Write-Output "Evidence written to $Out"
} finally {
    Pop-Location
    $env:PATH = $originalPath
    $env:MEDCALC_LEAN_BIN = $originalNative
    $env:PYTHONDONTWRITEBYTECODE = $originalBytecode
}
