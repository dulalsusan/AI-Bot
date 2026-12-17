[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$repoRoot = $PSScriptRoot
$originUrl = "https://github.com/dulalsusan/AI-Bot.git"

function Invoke-Checked {
    param(
        [string]$File,
        [string[]]$Arguments
    )

    & $File @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Command failed ($LASTEXITCODE): $File $($Arguments -join ' ')"
    }
}

function Test-FastApiHealth {
    param(
        [string]$Root,
        [string]$PythonPath
    )

    $apiDirectory = $null
    foreach ($candidate in @($Root, (Join-Path $Root "backend"))) {
        if (Test-Path (Join-Path $candidate "main.py")) {
            $apiDirectory = $candidate
            break
        }
    }
    if (-not $apiDirectory) {
        throw "Expected main.py at the repository root or in backend\."
    }

    $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $port = $listener.LocalEndpoint.Port
    $listener.Stop()

    $token = [guid]::NewGuid().ToString("N")
    $stdoutPath = Join-Path $env:TEMP "jobcoach-api-$token.out"
    $stderrPath = Join-Path $env:TEMP "jobcoach-api-$token.err"
    $server = $null

    try {
        $serverArguments = @("-m", "uvicorn", "main:app", "--host", "127.0.0.1", "--port", "$port")
        $server = Start-Process -FilePath $PythonPath -ArgumentList $serverArguments `
            -WorkingDirectory $apiDirectory -WindowStyle Hidden -PassThru `
            -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath

        $healthy = $false
        for ($attempt = 0; $attempt -lt 30; $attempt++) {
            if ($server.HasExited) {
                break
            }
            try {
                $response = Invoke-WebRequest -UseBasicParsing -Uri "http://127.0.0.1:$port/health" -TimeoutSec 2
                if ($response.StatusCode -eq 200) {
                    $healthy = $true
                    break
                }
            }
            catch {
                Start-Sleep -Seconds 1
            }
        }

        if (-not $healthy) {
            $serverOutput = ""
            if (Test-Path $stderrPath) {
                $serverOutput = Get-Content -LiteralPath $stderrPath -Raw
            }
            throw "FastAPI /health did not return HTTP 200. $serverOutput"
        }
    }
    finally {
        if ($server -and -not $server.HasExited) {
            Stop-Process -Id $server.Id -Force
        }
        Remove-Item -LiteralPath @($stdoutPath, $stderrPath) -Force -ErrorAction SilentlyContinue
    }
}

Push-Location $repoRoot
try {
    $copilotCommand = Get-Command copilot.cmd -ErrorAction SilentlyContinue
    if (-not $copilotCommand) {
        throw "GitHub Copilot CLI is not installed or not on PATH. Install it and run 'copilot login' first."
    }
    $npmCommand = Get-Command npm.cmd -ErrorAction SilentlyContinue
    if (-not $npmCommand) {
        throw "npm.cmd is required to verify the React app."
    }
    if (-not (Test-Path (Join-Path $repoRoot ".git"))) {
        throw "This folder is not initialized as a Git repository."
    }

    $actualOrigin = (& git remote get-url origin).Trim()
    if ($LASTEXITCODE -ne 0 -or $actualOrigin -ne $originUrl) {
        throw "The origin remote must be $originUrl"
    }

    $branch = (& git branch --show-current).Trim()
    if ($LASTEXITCODE -ne 0 -or $branch -ne "main") {
        throw "Run this command from the main branch."
    }

    $hasCommit = $true
    & git rev-parse --verify HEAD *> $null
    if ($LASTEXITCODE -ne 0) {
        $hasCommit = $false
    }
    if ($hasCommit) {
        $workingTree = @(& git status --porcelain)
        if ($LASTEXITCODE -ne 0 -or $workingTree.Count -gt 0) {
            throw "Working tree must be clean before starting. Commit or save your existing changes first."
        }
    }
    else {
        & git diff --cached --quiet
        if ($LASTEXITCODE -ne 0) {
            throw "The Git index must be empty before the first daily run."
        }
    }

    $progressPath = Join-Path $repoRoot "PROGRESS.md"
    $progress = Get-Content -LiteralPath $progressPath -Raw
    $dayMatch = [regex]::Match($progress, '(?m)^-\s+\*\*Current day:\*\*\s+(\d+)\s*$')
    if (-not $dayMatch.Success) {
        throw "Could not read the current day from PROGRESS.md."
    }
    $day = [int]$dayMatch.Groups[1].Value
    if ($day -lt 1 -or $day -gt 30) {
        throw "Current day must be between 1 and 30."
    }
    if ($day -eq 30 -and $progress -match '(?m)^\-\s+\*\*Status:\*\*.*Day 30 shipped') {
        throw "The 30-day plan is complete."
    }

    $prompt = @"
Read AGENTS.md, PRODUCT.md, PROGRESS.md, and docs/day-playbook.md. Implement exactly Day $day from the playbook; do not skip or add features. Run the relevant install/run/tests and fix failures. Do not commit, push, or run Git commands. Do not edit daily.ps1 or advance the Current day / Last ship fields in PROGRESS.md. After successful implementation and checks, add or update the Day $day row in the progress log with a concise, accurate summary. If you cannot complete or verify the day, stop and explain the blocker.
"@

    Write-Host "Running Copilot for Day $day..."
    $copilotArguments = @(
        "--autopilot",
        "--no-ask-user",
        "--max-autopilot-continues", "10",
        "--allow-all-tools",
        "--deny-tool", "shell(git:*)",
        "--trust-folder",
        "-p", $prompt
    )
    & $copilotCommand.Source @copilotArguments
    if ($LASTEXITCODE -ne 0) {
        throw "Copilot CLI did not complete successfully. No commit or push was made."
    }

    $progress = Get-Content -LiteralPath $progressPath -Raw
    $currentDayAfterAgent = [regex]::Match($progress, '(?m)^-\s+\*\*Current day:\*\*\s+(\d+)\s*$')
    if (-not $currentDayAfterAgent.Success -or [int]$currentDayAfterAgent.Groups[1].Value -ne $day) {
        throw "Copilot must leave the Current day field unchanged until verification is complete."
    }

    $pythonPath = Join-Path $repoRoot ".venv\Scripts\python.exe"
    if (-not (Test-Path $pythonPath)) {
        $pythonCommand = Get-Command python -ErrorAction SilentlyContinue
        if (-not $pythonCommand) {
            throw "Python is required to verify the FastAPI app."
        }
        $pythonPath = $pythonCommand.Source
    }

    $testDirectories = @((Join-Path $repoRoot "tests"), (Join-Path $repoRoot "backend\tests"))
    $hasPythonTests = $false
    foreach ($testDirectory in $testDirectories) {
        if (Test-Path $testDirectory) {
            $testFiles = @(Get-ChildItem -LiteralPath $testDirectory -File -Recurse |
                Where-Object { $_.Name -like "test_*.py" -or $_.Name -like "*_test.py" })
            if ($testFiles.Count -gt 0) {
                $hasPythonTests = $true
                break
            }
        }
    }
    if ($hasPythonTests) {
        Invoke-Checked $pythonPath @("-m", "pytest", "-q")
    }

    $frontendPath = Join-Path $repoRoot "frontend"
    $packagePath = Join-Path $frontendPath "package.json"
    if (-not (Test-Path $packagePath)) {
        throw "Expected frontend\package.json for the React app."
    }
    $package = Get-Content -LiteralPath $packagePath -Raw | ConvertFrom-Json
    if (-not $package.scripts.build) {
        throw "frontend\package.json must define a build script."
    }
    if (-not (Get-Command npm -ErrorAction SilentlyContinue)) {
        throw "npm is required to verify the React app."
    }
    Push-Location $frontendPath
    try {
        if (-not (Test-Path (Join-Path $frontendPath "node_modules"))) {
            if (Test-Path (Join-Path $frontendPath "package-lock.json")) {
                Invoke-Checked $npmCommand.Source @("ci")
            }
            else {
                Invoke-Checked $npmCommand.Source @("install")
            }
        }
        if ($package.scripts.lint) {
            Invoke-Checked $npmCommand.Source @("run", "lint")
        }
        Invoke-Checked $npmCommand.Source @("run", "build")

        $testScript = [string]$package.scripts.test
        if ($testScript -and $testScript -notmatch "no test specified") {
            if ($testScript -match "vitest") {
                Invoke-Checked $npmCommand.Source @("run", "test", "--", "--run")
            }
            elseif ($testScript -match "jest|react-scripts") {
                $previousCi = $env:CI
                $env:CI = "true"
                try {
                    Invoke-Checked $npmCommand.Source @("run", "test", "--", "--watchAll=false")
                }
                finally {
                    $env:CI = $previousCi
                }
            }
            else {
                throw "Add a non-interactive test command for frontend\package.json before shipping."
            }
        }
    }
    finally {
        Pop-Location
    }

    Test-FastApiHealth -Root $repoRoot -PythonPath $pythonPath

    $nextDay = [Math]::Min(30, $day + 1)
    $nextStatus = if ($day -eq 30) { "Day 30 shipped; 30-day plan complete." } else { "Day $day completed; Day $nextDay is next." }
    $date = Get-Date -Format "yyyy-MM-dd"
    $progress = [regex]::Replace($progress, '(?m)^-\s+\*\*Current day:\*\*\s+\d+\s*$', "- **Current day:** $nextDay")
    $progress = [regex]::Replace($progress, '(?m)^-\s+\*\*Status:\*\*.*$', "- **Status:** $nextStatus")
    $progress = [regex]::Replace($progress, '(?m)^-\s+\*\*Last ship:\*\*.*$', "- **Last ship:** Day $day ($date)")
    $summaryMatch = [regex]::Match($progress, "(?m)^\|\s*$day\s*\|\s*[^|]*\|\s*([^|]+)\|\s*$")
    if ($summaryMatch.Success) {
        $summary = $summaryMatch.Groups[1].Value.Trim()
        $progress = [regex]::Replace($progress, "(?m)^\|\s*$day\s*\|\s*[^|]*\|\s*[^|]+\|\s*$", "| $day | $date | $summary |")
    }
    else {
        $summary = "Day $day goal completed"
        $progress = $progress.TrimEnd() + "`r`n| $day | $date | Day $day goal completed |`r`n"
    }
    Set-Content -LiteralPath $progressPath -Value $progress -Encoding UTF8

    Invoke-Checked "git" @("add", "--all")
    $stagedFiles = @(& git diff --cached --name-only)
    $blockedFiles = @($stagedFiles | Where-Object {
        (($_ -match '(^|/)\.env($|\.)') -and ($_ -ne ".env.example")) -or
        ($_ -match '(^|/)(node_modules|\.venv|venv)(/|$)') -or
        ($_ -match '(^|/)(id_rsa|id_ed25519|[^/]+\.pem|[^/]+\.p12)$')
    })
    if ($blockedFiles.Count -gt 0) {
        throw "Refusing to commit sensitive or generated files: $($blockedFiles -join ', ')"
    }
    Invoke-Checked "git" @("diff", "--cached", "--check")

    & git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        throw "No changes to commit."
    }

    Invoke-Checked "git" @("commit", "-m", "day-${day}: $summary", "-m", "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>")
    Invoke-Checked "git" @("push", "--set-upstream", "origin", "main")
    Write-Host "Day $day passed verification and was pushed to origin/main."
}
finally {
    Pop-Location
}
