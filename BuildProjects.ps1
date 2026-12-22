# BuildProjects.ps1

function Invoke-BuildStep
{
    param (
        [string]$Name,
        [scriptblock]$Command
    )

    Write-Host "Building $Name..." -ForegroundColor Cyan
    & $Command

    if ($LASTEXITCODE -ne 0)
    {
        Write-Host "Failed to build $Name" -ForegroundColor Red
        exit $LASTEXITCODE
    }
}

Invoke-BuildStep "WebChangeWatcher.Core" { dotnet build "$PSScriptRoot\WebChangeWatcher.Core" }
Invoke-BuildStep "WebChangeWatcher.Api" { dotnet build "$PSScriptRoot\WebChangeWatcher.Api" }
Invoke-BuildStep "WebChangeWatcher.Web" { npm run build --prefix "$PSScriptRoot\WebChangeWatcher.Web" }
Invoke-BuildStep "WebChangeWatcher.Desktop" { dotnet build "$PSScriptRoot\WebChangeWatcher.Desktop"}

Write-Host "All projects built successfully" -ForegroundColor Green
