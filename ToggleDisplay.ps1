$ErrorActionPreference = "Stop"

# Use the script's directory if available, otherwise fall back to the hardcoded path
$tool = if ($PSScriptRoot) { Join-Path $PSScriptRoot "MultiMonitorTool.exe" } else { "C:\Tool\MultiMonitorTool.exe" }
$monitor = "\\.\DISPLAY1"

function Invoke-MMT {
    param([string[]]$Arguments)

    $global:LASTEXITCODE = 0
    & $tool @Arguments
    $code = $LASTEXITCODE

    if ($null -ne $code -and $code -ne 0) {
        throw "MultiMonitorTool command failed (exit $code): $($Arguments -join ' ')"
    }
}

function Get-MonitorState {
    # Use an explicit .csv extension because some CLI tools behave unexpectedly with .tmp files
    $csv = Join-Path ([IO.Path]::GetTempPath()) ("mmt_{0}.csv" -f ([guid]::NewGuid().ToString("N")))

    try {
        Invoke-MMT @("/scomma", $csv)

        # Wait briefly for the CSV file to appear and finish flushing
        for ($i = 0; $i -lt 10; $i++) {
            if ((Test-Path -LiteralPath $csv) -and (Get-Item -LiteralPath $csv).Length -gt 0) {
                break
            }
            Start-Sleep -Milliseconds 100
        }

        if (!(Test-Path -LiteralPath $csv) -or (Get-Item -LiteralPath $csv).Length -eq 0) {
            throw "Failed to export monitor info (CSV file is missing or empty)."
        }

        $row = Import-Csv -LiteralPath $csv |
            Where-Object { $_.Name -eq $monitor } |
            Select-Object -First 1

        if (!$row) {
            throw "Display ($monitor) was not found."
        }

        if ($row.'Current Scale' -notmatch '(\d+)') {
            throw "Cannot read current display scale."
        }

        $scale = [int]$Matches[1]
        $orientationText = [string]$row.Orientation

        if ($orientationText -match '(?<!\d)(270)(?!\d)') {
            $portrait = $true
            $orientationValue = 270
        }
        elseif ($orientationText -match '(?<!\d)(90)(?!\d)') {
            $portrait = $true
            $orientationValue = 90
        }
        elseif ($orientationText -match '(?<!\d)(180)(?!\d)') {
            $portrait = $false
            $orientationValue = 180
        }
        elseif ($orientationText -match '(?<!\d)(0)(?!\d)' -or $orientationText -match 'Default' -or $orientationText -match 'Landscape') {
            if ($row.Resolution -match '(\d+)\s*[xX]\s*(\d+)') {
                $portrait = [int]$Matches[1] -lt [int]$Matches[2]
                $orientationValue = if ($portrait) { 90 } else { 0 }
            }
            else {
                $portrait = $false
                $orientationValue = 0
            }
        }
        elseif ($orientationText -match 'Portrait') {
            $portrait = $true
            $orientationValue = 90
        }
        else {
            if ($row.Resolution -notmatch '(\d+)\s*[xX]\s*(\d+)') {
                throw "Cannot determine screen orientation."
            }

            $portrait = [int]$Matches[1] -lt [int]$Matches[2]
            $orientationValue = if ($portrait) { 90 } else { 0 }
        }

        return [PSCustomObject]@{
            Portrait    = $portrait
            Orientation = $orientationValue
            Scale       = $scale
        }
    }
    finally {
        Remove-Item -LiteralPath $csv -Force -ErrorAction SilentlyContinue
    }
}

try {
    if (!(Test-Path -LiteralPath $tool)) {
        throw "MultiMonitorTool.exe was not found at: $tool"
    }

    $old = Get-MonitorState

    # Determine target settings based on actual screen orientation
    if ($old.Portrait) {
        $targetOrientation = 0
        $targetScale = 100
    }
    else {
        $targetOrientation = 90
        $targetScale = 150
    }

    # Apply the new settings with rollback on failure
    try {
        Invoke-MMT @("/SetScale", $monitor, "$targetScale")
        Invoke-MMT @("/SetOrientation", $monitor, "$targetOrientation")

        # Wait and verify that the new settings were actually applied
        $verified = $false

        for ($i = 0; $i -lt 12; $i++) {
            Start-Sleep -Milliseconds 500
            $current = Get-MonitorState

            if (
                $current.Portrait -eq ($targetOrientation -eq 90) -and
                $current.Scale -eq $targetScale
            ) {
                $verified = $true
                break
            }
        }

        if (!$verified) {
            throw "The requested display settings were not confirmed within the timeout."
        }
    }
    catch {
        # Attempt to restore the exact original display state
        try {
            Invoke-MMT @("/SetOrientation", $monitor, "$($old.Orientation)")
            Invoke-MMT @("/SetScale", $monitor, "$($old.Scale)")
        }
        catch {}

        throw
    }
}
catch {
    Add-Type -AssemblyName System.Windows.Forms

    [System.Windows.Forms.MessageBox]::Show(
        $_.Exception.Message,
        "Display Toggle",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Error
    ) | Out-Null
}
