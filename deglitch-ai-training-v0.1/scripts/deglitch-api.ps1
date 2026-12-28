param(
    [ValidateSet("start","stop","status")]
    [string]$Action = "status"
)

$Root = Split-Path -Parent $PSScriptRoot
$Python = Join-Path $Root ".venv\Scripts\python.exe"
$LogDir = Join-Path $Root "logs\api"
$PidFile = Join-Path $LogDir "api.pid"
$OutLog = Join-Path $LogDir "stdout.log"
$ErrLog = Join-Path $LogDir "stderr.log"
$Url = "http://127.0.0.1:8765/health"

New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

function Get-ApiHealth {
    try {
        Invoke-RestMethod -Uri $Url -TimeoutSec 2
    } catch {
        $null
    }
}

switch ($Action) {
    "start" {
        $Health = Get-ApiHealth

        if ($Health) {
            Write-Host "DēGlitch AI API is already running." -ForegroundColor Green
            $Health | ConvertTo-Json -Depth 5
            exit 0
        }

        if (-not (Test-Path $Python)) {
            Write-Host "Python environment not found." -ForegroundColor Red
            exit 1
        }

        $Process = Start-Process `
            -FilePath $Python `
            -ArgumentList @("-m","uvicorn","api.main:app","--host","127.0.0.1","--port","8765") `
            -WorkingDirectory $Root `
            -WindowStyle Hidden `
            -RedirectStandardOutput $OutLog `
            -RedirectStandardError $ErrLog `
            -PassThru

        Set-Content $PidFile $Process.Id

        Start-Sleep -Seconds 3
        $Health = Get-ApiHealth

        if ($Health) {
            Write-Host "DēGlitch AI API started successfully." -ForegroundColor Green
            $Health | ConvertTo-Json -Depth 5
        } else {
            Write-Host "API startup failed. Check logs:" -ForegroundColor Red
            Get-Content $ErrLog -Tail 30
        }
    }

    "status" {
        $Health = Get-ApiHealth

        if ($Health) {
            Write-Host "DēGlitch AI API ONLINE" -ForegroundColor Green
            $Health | ConvertTo-Json -Depth 5
        } else {
            Write-Host "DēGlitch AI API OFFLINE" -ForegroundColor Yellow
        }
    }

    "stop" {
        if (Test-Path $PidFile) {
            $ApiProcessId = [int](Get-Content $PidFile)
            $Process = Get-Process -Id $ApiProcessId -ErrorAction SilentlyContinue

            if ($Process) {
                Stop-Process -Id $ApiProcessId -Force
                Write-Host "DēGlitch AI API stopped." -ForegroundColor Yellow
            } else {
                Write-Host "API process is already stopped."
            }

            Remove-Item $PidFile -Force -ErrorAction SilentlyContinue
        } else {
            Write-Host "No API PID file found."
        }
    }
}
