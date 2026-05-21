param(
    [string]$SshHost = "agents_ops",
    [int]$LocalPort = 18789,
    [string]$RemoteHost = "127.0.0.1",
    [int]$RemotePort = 18789,
    [string]$OpenClawPath = "/usr/bin/openclaw",
    [int]$StartupTimeoutSeconds = 10
)

function Test-LocalPortListening {
    param([int]$Port)

    try {
        $null = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction Stop
        return $true
    }
    catch {
        return $false
    }
}

function Get-ExistingTunnelProcess {
    param([int]$Port)

    $procs = Get-CimInstance Win32_Process -Filter "Name = 'ssh.exe'" -ErrorAction SilentlyContinue
    foreach ($proc in $procs) {
        if ($proc.CommandLine -match [regex]::Escape("-L ${Port}:127.0.0.1:${Port}")) {
            return $proc
        }
    }

    return $null
}

function Start-SshTunnel {
    param(
        [string]$SshHost,
        [int]$LocalPort,
        [string]$RemoteHost,
        [int]$RemotePort
    )

    $args = @(
        "-o", "BatchMode=yes",
        "-o", "ExitOnForwardFailure=yes",
        "-N",
        "-L", "${LocalPort}:$($RemoteHost):$($RemotePort)",
        $SshHost
    )

    return Start-Process `
        -FilePath "ssh" `
        -ArgumentList $args `
        -WindowStyle Hidden `
        -PassThru
}

function Wait-ForLocalPort {
    param(
        [int]$Port,
        [int]$TimeoutSeconds
    )

    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)

    while ((Get-Date) -lt $deadline) {
        if (Test-LocalPortListening -Port $Port) {
            return $true
        }
        Start-Sleep -Milliseconds 250
    }

    return $false
}

function Get-DashboardUrl {
    param(
        [string]$SshHost,
        [string]$OpenClawPath
    )

    $raw = ssh $SshHost "$OpenClawPath dashboard --no-open"

    if (-not $raw) {
        throw "Failed to get dashboard URL from gateway."
    }

    $match = [regex]::Match($raw, 'http://127\.0\.0\.1:(\d+)/(#token=[A-Za-z0-9]+)?')
    if (-not $match.Success) {
        throw "Could not find tokenized dashboard URL in output.`n$raw"
    }

    return $match.Value
}

$tunnelStartedByScript = $false
$tunnelProcess = $null

try {
    $existingTunnel = Get-ExistingTunnelProcess -Port $LocalPort

    if ($existingTunnel -or (Test-LocalPortListening -Port $LocalPort)) {
        Write-Host "Reusing existing tunnel on localhost:$LocalPort"
    }
    else {
        Write-Host "Starting SSH tunnel on localhost:$LocalPort ..."
        $tunnelProcess = Start-SshTunnel `
            -SshHost $SshHost `
            -LocalPort $LocalPort `
            -RemoteHost $RemoteHost `
            -RemotePort $RemotePort

        $tunnelStartedByScript = $true

        if (-not (Wait-ForLocalPort -Port $LocalPort -TimeoutSeconds $StartupTimeoutSeconds)) {
            if ($tunnelProcess -and -not $tunnelProcess.HasExited) {
                Stop-Process -Id $tunnelProcess.Id -Force
            }
            throw "SSH tunnel did not become ready on localhost:$LocalPort within $StartupTimeoutSeconds seconds."
        }
    }

    $remoteUrl = Get-DashboardUrl -SshHost $SshHost -OpenClawPath $OpenClawPath
    $localUrl = $remoteUrl -replace "127\.0\.0\.1:$RemotePort", "127.0.0.1:$LocalPort"

    Write-Host "Opening $localUrl"
    Start-Process $localUrl | Out-Null

    Write-Host ""
    Write-Host "OpenClaw dashboard is open."
    if ($tunnelStartedByScript) {
        Write-Host "Press any key to close the SSH tunnel..."
        [void][System.Console]::ReadKey($true)

        if ($tunnelProcess -and -not $tunnelProcess.HasExited) {
            Stop-Process -Id $tunnelProcess.Id -Force
            Write-Host "Tunnel closed."
        }
    }
    else {
        Write-Host "Press any key to exit. Existing tunnel left running."
        [void][System.Console]::ReadKey($true)
    }
}
catch {
    Write-Error $_
    exit 1
}