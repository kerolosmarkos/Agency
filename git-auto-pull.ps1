$repoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $repoRoot

$logPath = Join-Path $repoRoot '.git\git-auto-pull.log'
$git = 'C:\Program Files\Git\cmd\git.exe'

function Write-SyncLog {
    param([string]$Message)
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $Message" | Add-Content -Path $logPath -Encoding UTF8
}

Write-SyncLog 'START'

if (-not (Test-Path $git)) {
    Write-SyncLog "ERROR: git not found at $git"
    exit 1
}

$localChanges = & $git status --porcelain
if ($localChanges) {
    Write-SyncLog 'SKIP: local uncommitted changes detected.'
    exit 0
}

$branch = & $git rev-parse --abbrev-ref HEAD

& $git fetch origin --prune 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-SyncLog 'ERROR: git fetch failed.'
    exit 1
}

& $git pull --ff-only origin $branch 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-SyncLog 'ERROR: git pull failed.'
    exit 1
}

Write-SyncLog "OK: pulled origin/$branch"
