# Colour-coded corner pop-up for Claude Code hooks. Not subject to Windows Do Not Disturb.
# Started detached by notify.ps1:  popup.ps1 <base64 JSON {state,title,text}>
param([string]$Data)
$ErrorActionPreference = 'SilentlyContinue'
$info = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Data)) | ConvertFrom-Json

# Only one pop-up at a time: close the previous one
$pidFile = Join-Path $PSScriptRoot 'popup.pid'
if (Test-Path $pidFile) { Stop-Process -Id ([int](Get-Content $pidFile)) -Force -ErrorAction SilentlyContinue }
Set-Content $pidFile $PID

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @"
using System.Windows.Forms;
public class QuietForm : Form {
    protected override bool ShowWithoutActivation { get { return true; } }   // don't steal focus
    protected override CreateParams CreateParams {
        get { CreateParams cp = base.CreateParams; cp.ExStyle |= 0x08000088; return cp; } // topmost, toolwindow, noactivate
    }
}
"@

$palette = @{
    done  = @{ Back = '#1E7B34'; Accent = '#34C759' }
    input = @{ Back = '#8A6A00'; Accent = '#FFCC00' }
    error = @{ Back = '#8E1B1B'; Accent = '#FF3B30' }
}[$info.state]

$W = 380; $H = 96
$f = New-Object QuietForm
$f.FormBorderStyle = 'None'; $f.StartPosition = 'Manual'; $f.ShowInTaskbar = $false; $f.TopMost = $true
$f.BackColor = [Drawing.ColorTranslator]::FromHtml($palette.Back)
$f.Size = New-Object Drawing.Size $W, $H
$wa = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$f.Location = New-Object Drawing.Point ($wa.Right - $W - 16), ($wa.Bottom - $H - 16)
$f.Opacity = 0.97
$f.Region = [Drawing.Region]::FromHrgn((Add-Type -MemberDefinition '[DllImport("gdi32.dll")] public static extern System.IntPtr CreateRoundRectRgn(int a,int b,int c,int d,int e,int f);' -Name G -Namespace R -PassThru)::CreateRoundRectRgn(0, 0, $W + 1, $H + 1, 18, 18))

# Light texture: soft top-to-bottom gradient + faint falling snow (kept away from the icon)
$base = [Drawing.ColorTranslator]::FromHtml($palette.Back)
$bg = New-Object Drawing.Bitmap $W, $H
$g = [Drawing.Graphics]::FromImage($bg)
$g.SmoothingMode = 'AntiAlias'
$top = [Drawing.Color]::FromArgb([Math]::Min(255, $base.R + 28), [Math]::Min(255, $base.G + 28), [Math]::Min(255, $base.B + 28))
$bot = [Drawing.Color]::FromArgb([int]($base.R * 0.75), [int]($base.G * 0.75), [int]($base.B * 0.75))
$grad = New-Object Drawing.Drawing2D.LinearGradientBrush ((New-Object Drawing.Rectangle 0, 0, $W, $H), $top, $bot, 90)
$g.FillRectangle($grad, 0, 0, $W, $H)
$rnd = New-Object Random
for ($i = 0; $i -lt 55; $i++) {
    $x = $rnd.Next(92, $W); $y = $rnd.Next(0, $H)
    $d = 1.5 + $rnd.NextDouble() * 3
    $alpha = $rnd.Next(18, 55)
    $g.FillEllipse((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb($alpha, 255, 255, 255))), $x, $y, $d, $d)
}
# Soft dark disc behind the icon so it stands out from the texture
$g.FillEllipse((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(45, 0, 0, 0))), 14, 10, 76, 76)
$g.Dispose()
$f.BackgroundImage = $bg

# Accent stripe
$stripe = New-Object Windows.Forms.Panel
$stripe.BackColor = [Drawing.ColorTranslator]::FromHtml($palette.Accent)
$stripe.SetBounds(0, 0, 8, $H); $f.Controls.Add($stripe)

# Icon
$iconPath = Join-Path $PSScriptRoot "icons\$($info.state).png"
$pic = New-Object Windows.Forms.PictureBox
$pic.SetBounds(20, 16, 64, 64); $pic.SizeMode = 'Zoom'; $pic.BackColor = 'Transparent'
if (Test-Path $iconPath) { $pic.Image = [Drawing.Image]::FromStream((New-Object IO.MemoryStream (,[IO.File]::ReadAllBytes($iconPath)))) }
$f.Controls.Add($pic)

$title = New-Object Windows.Forms.Label
$title.Text = $info.title; $title.BackColor = 'Transparent'; $title.ForeColor = 'White'; $title.AutoEllipsis = $true
$title.Font = New-Object Drawing.Font 'Segoe UI Semibold', 11.5
$title.SetBounds(96, 16, ($W - 110), 26); $f.Controls.Add($title)

$text = New-Object Windows.Forms.Label
$text.Text = $info.text; $text.BackColor = 'Transparent'; $text.ForeColor = [Drawing.Color]::FromArgb(235, 255, 255, 255); $text.AutoEllipsis = $true
$text.Font = New-Object Drawing.Font 'Segoe UI', 9.75
$text.SetBounds(96, 44, ($W - 110), 40); $f.Controls.Add($text)

# Click anywhere to dismiss; auto-close after a while (errors and input stay longer)
$close = { $f.Close() }
foreach ($c in @($f, $stripe, $pic, $title, $text)) { $c.Add_Click($close); $c.Cursor = 'Hand' }
$timer = New-Object Windows.Forms.Timer
$timer.Interval = if ($info.state -eq 'done') { 8000 } else { 20000 }
$timer.Add_Tick($close); $timer.Start()

if ($env:POPUP_PREVIEW) {   # render to a PNG instead of showing (for checking the look)
    $f.Location = New-Object Drawing.Point -2000, -2000; $f.Show(); [Windows.Forms.Application]::DoEvents()
    $shot = New-Object Drawing.Bitmap $W, $H; $f.DrawToBitmap($shot, (New-Object Drawing.Rectangle 0, 0, $W, $H)); $shot.Save($env:POPUP_PREVIEW); exit
}
[Windows.Forms.Application]::Run($f)
if ((Get-Content $pidFile -ErrorAction SilentlyContinue) -eq "$PID") { Remove-Item $pidFile -ErrorAction SilentlyContinue }
