# Claude Code traffic-light notifications: Windows toast + sound.
#   green  = done   (Stop)
#   yellow = input  (Notification: permission prompt / waiting for you)
#   red    = error  (StopFailure: turn ended on an API error)
param([ValidateSet('done', 'input', 'error')][string]$State = 'done')

$ErrorActionPreference = 'SilentlyContinue'

# Hook payload (JSON on stdin): cwd, message, ...
$payload = $null
try { $raw = [Console]::In.ReadToEnd(); if ($raw) { $payload = $raw | ConvertFrom-Json } } catch {}
$project = if ($payload.cwd) { Split-Path $payload.cwd -Leaf } else { '' }

$cfg = @{
    done  = @{ Color = '#2EB82E'; Title = 'Claude: task finished';  Text = 'Done. Your turn.';            Sound = 'Asterisk' }
    input = @{ Color = '#F2C200'; Title = 'Claude: needs your input'; Text = 'Waiting for you.';          Sound = 'Exclamation' }
    error = @{ Color = '#E03131'; Title = 'Claude: stopped with an error'; Text = 'The turn failed.';     Sound = 'Hand' }
}[$State]

if ($State -eq 'input' -and $payload.message) { $cfg.Text = [string]$payload.message }
if ($State -eq 'error' -and $payload.error)   { $cfg.Text = [string]$payload.error }
if ($project) { $cfg.Title = "$($cfg.Title) - $project" }

# Traffic-light icon (made once, then cached)
$iconDir = Join-Path $PSScriptRoot 'icons'
$icon = Join-Path $iconDir "$State.png"
if (-not (Test-Path $icon)) {
    New-Item -ItemType Directory -Force $iconDir | Out-Null
    Add-Type -AssemblyName System.Drawing
    $bmp = New-Object System.Drawing.Bitmap 96, 96
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.Clear([System.Drawing.Color]::Transparent)
    $brush = New-Object System.Drawing.SolidBrush ([System.Drawing.ColorTranslator]::FromHtml($cfg.Color))
    $g.FillEllipse($brush, 4, 4, 88, 88)
    $bmp.Save($icon, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
}

# Colour-coded corner pop-up (own window, so Windows Do Not Disturb can't hide it).
# Started detached so Claude Code isn't kept waiting while it is on screen.
$json = @{ state = $State; title = $cfg.Title; text = $cfg.Text } | ConvertTo-Json -Compress
$b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json))
Start-Process powershell -WindowStyle Hidden -ArgumentList @(
    '-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$(Join-Path $PSScriptRoot 'popup.ps1')`"", $b64)

# Sound (different per state)
[System.Media.SystemSounds]::($cfg.Sound).Play()
Start-Sleep -Milliseconds 700   # let the sound finish before the process exits
exit 0
