# Installs (or removes) the Jingle Bells Traffic Light hooks for Claude Code.
#   .\install.ps1              install with the Christmas icons
#   .\install.ps1 -Classic     install with plain green / yellow / red dots
#   .\install.ps1 -Uninstall   remove the hooks and files
param(
    [switch]$Classic,
    [switch]$Uninstall,
    [string]$SettingsPath = (Join-Path $env:USERPROFILE '.claude\settings.json'),
    [string]$InstallDir   = (Join-Path $env:USERPROFILE '.claude\hooks\jingle-traffic-light')
)
$ErrorActionPreference = 'Stop'
$script = (Join-Path $InstallDir 'notify.ps1') -replace '\\', '/'
$events = [ordered]@{ Stop = 'done'; Notification = 'input'; StopFailure = 'error' }

function Read-Settings {
    if (Test-Path $SettingsPath) {
        $raw = [IO.File]::ReadAllText($SettingsPath)
        if ($raw.Trim()) { return $raw | ConvertFrom-Json }
    }
    return New-Object PSObject
}

function Save-Settings($obj) {
    if (Test-Path $SettingsPath) { Copy-Item $SettingsPath "$SettingsPath.bak" -Force }
    New-Item -ItemType Directory -Force (Split-Path $SettingsPath) | Out-Null
    $json = $obj | ConvertTo-Json -Depth 50
    [IO.File]::WriteAllText($SettingsPath, $json, (New-Object Text.UTF8Encoding $false))
}

# Our hook entries are the ones that run our notify.ps1
function Test-Ours($entry) {
    [bool](@($entry.hooks) | Where-Object { $_.command -and $_.command.Contains($script) })
}
function Remove-Ours($entries) {
    @(@($entries) | Where-Object { -not (Test-Ours $_) })
}

# Close a card that is still on screen, so its files can be replaced
function Close-Popup {
    $pidFile = Join-Path $InstallDir 'popup.pid'
    if (Test-Path $pidFile) {
        Stop-Process -Id ([int](Get-Content $pidFile)) -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 300
        Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
    }
}

$settings = Read-Settings
if (-not $settings.PSObject.Properties['hooks']) {
    $settings | Add-Member -NotePropertyName hooks -NotePropertyValue (New-Object PSObject)
}

if ($Uninstall) {
    foreach ($ev in $events.Keys) {
        if ($settings.hooks.PSObject.Properties[$ev]) {
            $left = @(Remove-Ours $settings.hooks.$ev)
            if ($left.Count) { $settings.hooks.$ev = $left } else { $settings.hooks.PSObject.Properties.Remove($ev) }
        }
    }
    Save-Settings $settings
    Close-Popup
    if (Test-Path $InstallDir) { Remove-Item $InstallDir -Recurse -Force }
    Write-Host "Removed. Your previous settings were saved as $SettingsPath.bak"
    exit 0
}

# Copy the scripts and icons
Close-Popup
$src = Join-Path $PSScriptRoot 'hooks'
New-Item -ItemType Directory -Force (Join-Path $InstallDir 'icons') | Out-Null
Copy-Item (Join-Path $src '*.ps1') $InstallDir -Force
$iconSrc = if ($Classic) { Join-Path $src 'icons\classic' } else { Join-Path $src 'icons' }
Copy-Item (Join-Path $iconSrc '*.png') (Join-Path $InstallDir 'icons') -Force

# Add the hooks (replacing an earlier install of ours, keeping everything else)
foreach ($ev in $events.Keys) {
    $ours = [pscustomobject]@{
        hooks = @([pscustomobject]@{
            type    = 'command'
            command = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$script`" $($events[$ev])"
            timeout = 15
        })
    }
    $existing = if ($settings.hooks.PSObject.Properties[$ev]) { Remove-Ours $settings.hooks.$ev } else { @() }
    $settings.hooks | Add-Member -NotePropertyName $ev -NotePropertyValue (@($existing) + $ours) -Force
}
Save-Settings $settings

Write-Host "Installed to $InstallDir"
Write-Host "Hooks added to $SettingsPath (old version saved as .bak)."
Write-Host "Restart Claude Code (or open /hooks once) to switch it on."

# Show a sample card so you can see it works
'{"message":"Installed! This is the yellow \"needs your input\" card."}' |
    powershell -NoProfile -ExecutionPolicy Bypass -File $script input
