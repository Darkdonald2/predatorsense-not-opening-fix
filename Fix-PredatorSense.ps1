<#
.SYNOPSIS
  Fixes PredatorSense showing its loading animation and then closing.

.DESCRIPTION
  Adds the setting that newer PredatorSense app versions expect in Feature.ini:

      [AdapterType]
      SupportTwoAC=0

  Without it, the app's charger check fails and the main window never appears.
  The script changes nothing if the setting is already there, and it makes a
  backup next to the file before changing it.

.PARAMETER Undo
  Removes the setting again.

.PARAMETER FeatureIni
  Path to Feature.ini. Only needed for testing on a copy.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\Fix-PredatorSense.ps1

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\Fix-PredatorSense.ps1 -Undo
#>
[CmdletBinding()]
param(
    [switch]$Undo,
    [string]$FeatureIni = (Join-Path $env:ProgramData 'OEM\PredatorSense\Feature.ini')
)

$ErrorActionPreference = 'Stop'
$section = 'AdapterType'
$key = 'SupportTwoAC'

# The Windows INI functions keep the file's own encoding and layout.
Add-Type -Namespace PredatorSenseFix -Name Ini -MemberDefinition @'
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
public static extern int GetPrivateProfileStringW(string section, string key, string fallback, System.Text.StringBuilder value, int size, string path);
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
public static extern bool WritePrivateProfileStringW(string section, string key, string value, string path);
'@

function Get-Setting {
    $buffer = New-Object System.Text.StringBuilder 255
    $null = [PredatorSenseFix.Ini]::GetPrivateProfileStringW($section, $key, '', $buffer, 255, $FeatureIni)
    $buffer.ToString()
}

function Set-Setting([object]$Value) {
    # NullString is needed because PowerShell turns $null into an empty string.
    if ($null -eq $Value) { $Value = [NullString]::Value }
    if (-not [PredatorSenseFix.Ini]::WritePrivateProfileStringW($section, $key, $Value, $FeatureIni)) {
        $code = [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()
        throw "Could not write to $FeatureIni (Windows error $code)."
    }
}

if (-not (Test-Path -LiteralPath $FeatureIni -PathType Leaf)) {
    Write-Host "Feature.ini was not found at $FeatureIni" -ForegroundColor Red
    Write-Host 'Install the PredatorSense service for your model from the Acer support site first.'
    exit 1
}
$FeatureIni = (Resolve-Path -LiteralPath $FeatureIni).ProviderPath

$current = Get-Setting
$number = 0
$isValid = [int]::TryParse($current, [ref]$number)

if (-not $Undo -and $isValid) {
    Write-Host "Nothing to do: $key is already set to $number." -ForegroundColor Green
    Write-Host 'If PredatorSense still closes after its loading animation, the cause is something else.'
    exit 0
}
if ($Undo -and $current -eq '') {
    Write-Host 'Nothing to undo: the setting is not in Feature.ini.' -ForegroundColor Green
    exit 0
}

# The real file can only be changed by an administrator.
$realFile = Join-Path $env:ProgramData 'OEM\PredatorSense\Feature.ini'
$principal = New-Object Security.Principal.WindowsPrincipal ([Security.Principal.WindowsIdentity]::GetCurrent())
$isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if ($FeatureIni -eq $realFile -and -not $isAdmin) {
    Write-Host 'Asking for administrator approval...'
    $arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    if ($Undo) { $arguments += ' -Undo' }
    try { $process = Start-Process powershell.exe -Verb RunAs -ArgumentList $arguments -Wait -PassThru }
    catch { Write-Host 'Administrator approval was declined. Nothing was changed.' -ForegroundColor Yellow; exit 1 }
    if ($process.ExitCode -ne 0) { Write-Host 'The change did not work.' -ForegroundColor Red; exit 1 }
    if ($Undo) { Write-Host 'Undone. The setting was removed.' -ForegroundColor Green }
    else { Write-Host 'Fixed. Open PredatorSense to check.' -ForegroundColor Green }
    exit 0
}

try {
    $backup = '{0}.{1}.bak' -f $FeatureIni, (Get-Date -Format 'yyyyMMdd-HHmmss')
    Copy-Item -LiteralPath $FeatureIni -Destination $backup
    Write-Host "Backup: $backup"

    if ($Undo) {
        Set-Setting $null
        if ((Get-Setting) -ne '') { throw 'The setting is still there.' }
        Write-Host 'Undone. The setting was removed.' -ForegroundColor Green
    }
    else {
        Set-Setting '0'
        if ((Get-Setting) -ne '0') { throw 'The setting did not save.' }
        Write-Host 'Fixed. Open PredatorSense to check.' -ForegroundColor Green
    }
    exit 0
}
catch {
    Write-Host "Failed: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
