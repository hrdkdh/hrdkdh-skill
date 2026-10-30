[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectPath,

    [string]$Distro = "Ubuntu-24.04"
)

$ErrorActionPreference = "Stop"
$project = (Resolve-Path -LiteralPath $ProjectPath).Path
$currentIdentity = (& whoami | Out-String).Trim()

if (-not (Test-Path -LiteralPath (Join-Path $project "Dockerfile") -PathType Leaf)) {
    throw "Dockerfile not found in: $project"
}

$dockerIgnore = Join-Path $project ".dockerignore"
if (-not (Test-Path -LiteralPath $dockerIgnore -PathType Leaf)) {
    Write-Warning ".dockerignore is missing"
} else {
    $ignoreText = Get-Content -Raw -LiteralPath $dockerIgnore
    foreach ($requiredPattern in @(".env", ".git", ".venv", "*.db")) {
        if ($ignoreText -notmatch [regex]::Escape($requiredPattern)) {
            Write-Warning ".dockerignore does not mention $requiredPattern"
        }
    }
}

$registered = Get-ChildItem "HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss" |
    ForEach-Object { (Get-ItemProperty $_.PSPath).DistributionName }
if ($registered -notcontains $Distro) {
    throw "WSL distribution is not registered for Windows identity '$currentIdentity': $Distro. WSL registrations are per-user; an elevated or sandboxed process may not share the interactive user's HKCU registration."
}

$previousLocation = Get-Location
$previousWslUtf8 = $env:WSL_UTF8
$launchAttempts = 0
$dockerAttempts = 0
try {
    Set-Location "$env:SystemDrive\"
    $env:WSL_UTF8 = "1"

    foreach ($attempt in 1..3) {
        $launchAttempts = $attempt
        & wsl.exe -d $Distro -u root --cd / --exec /bin/true 2>$null | Out-Null
        $launchExit = $LASTEXITCODE
        if ($launchExit -eq 0) {
            break
        }
        Start-Sleep -Milliseconds 800
    }

    if ($launchExit -ne 0) {
        throw "WSL launch probe failed after $launchAttempts attempts (exit=$launchExit, identity=$currentIdentity). If exit is -1, inspect the WSL relay before retrying a build."
    }

    foreach ($attempt in 1..3) {
        $dockerAttempts = $attempt
        # Use --exec and a delimiter that is not a shell metacharacter. With
        # `--` and `|`, WSL can invoke the default shell and parse the format
        # string as a pipeline instead of passing it to Docker.
        $probe = & wsl.exe -d $Distro -u root --cd / --exec docker info --format '{{.ServerVersion}}::{{.OSType}}::{{.Architecture}}::{{.Driver}}' 2>&1
        $probeExit = $LASTEXITCODE
        if ($probeExit -eq 0) {
            break
        }
        if ($probeExit -ne -1) {
            break
        }
        Start-Sleep -Milliseconds 800
    }
} finally {
    Set-Location $previousLocation
    $env:WSL_UTF8 = $previousWslUtf8
}

if ($probeExit -ne 0) {
    $detail = ($probe | Out-String).Trim()
    if (-not $detail) {
        $detail = "no diagnostic output"
    }
    throw "WSL Docker daemon check failed (exit=$probeExit): $detail. If exit is -1, inspect the WSL relay before retrying a build."
}

$parts = (($probe | Out-String).Trim()) -split '::'
if ($parts.Count -ne 4) {
    throw "Unexpected docker info output: $probe"
}
$parts = @($parts | ForEach-Object { $_.Trim() })

[pscustomobject]@{
    ProjectPath         = $project
    WindowsIdentity     = $currentIdentity
    Distro              = $Distro
    LaunchProbeAttempts = $launchAttempts
    DockerProbeAttempts = $dockerAttempts
    DockerServer        = $parts[0]
    OS                  = $parts[1]
    Architecture        = $parts[2]
    StorageDriver       = $parts[3]
    Ready               = ($parts[1] -eq "linux" -and $parts[2] -eq "x86_64")
} | Format-List
