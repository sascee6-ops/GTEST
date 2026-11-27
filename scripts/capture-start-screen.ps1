#Requires -Version 5.1
<#
  Launches GL2.exe (Gacha Life 2, Adobe AIR captive runtime) and captures
  screenshots of the start screen at several moments after the game window
  appears.

  Outputs (into <repo>/screenshots/):
    start-screen-<NNN>s.png  - raw captures at each offset
    start-screen.png         - canonical capture (the latest successful one)
    capture.log              - diagnostics (window titles, errors)

  Exit code: 0 if the game window appeared AND at least one screenshot was
  captured, 1 otherwise.
#>
param(
    [int]$WindowTimeoutSec = 120,
    [int[]]$CaptureOffsetsSec = @(20, 45, 75, 110)
)

$ErrorActionPreference = 'Continue'

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

$outDir = Join-Path $repoRoot 'screenshots'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$logPath = Join-Path $outDir 'capture.log'

# Start every run clean so stale files from previous runs cannot leak into
# the artifact or the canonical start-screen.png.
Get-ChildItem -Path $outDir -Filter 'start-screen*.png' -ErrorAction SilentlyContinue |
    Remove-Item -Force
if (Test-Path -LiteralPath $logPath) { Remove-Item -LiteralPath $logPath -Force }

function Log([string]$Message) {
    $line = '[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
    Write-Host $line
    Add-Content -LiteralPath $logPath -Value $line
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
namespace Gl2Shot {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
    public static class Win32 {
        [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hwnd, IntPtr hdc, int flags);
        [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
        [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
        [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    }
}
'@

function Focus-GameWindow {
    param([IntPtr]$Hwnd)
    if ($Hwnd -eq [IntPtr]::Zero) { return }
    try {
        [void][Gl2Shot.Win32]::SetForegroundWindow($Hwnd)
    } catch {}
}

function Capture-ScreenShot {
    param(
        [string]$Path,
        [IntPtr]$Hwnd
    )

    # Method 1: capture the whole (virtual) desktop.
    try {
        $bounds = [System.Windows.Forms.SystemInformation]::VirtualScreen
        if ($bounds.Width -gt 0 -and $bounds.Height -gt 0) {
            $bmp = [System.Drawing.Bitmap]::new($bounds.Width, $bounds.Height)
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            try {
                $g.CopyFromScreen($bounds.Location, [System.Drawing.Point]::Empty, $bounds.Size)
                $bmp.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
                Log "Saved $Path (desktop $($bounds.Width)x$($bounds.Height))"
                return $true
            }
            finally { $g.Dispose(); $bmp.Dispose() }
        }
        else { Log 'VirtualScreen has zero size' }
    }
    catch { Log "Desktop capture failed: $($_.Exception.Message)" }

    # Method 2: PrintWindow fallback (works when screen capture is unavailable).
    if ($Hwnd -ne [IntPtr]::Zero) {
        try {
            $rect = New-Object Gl2Shot.RECT
            if ([Gl2Shot.Win32]::GetWindowRect($Hwnd, [ref]$rect)) {
                $w = $rect.Right - $rect.Left
                $h = $rect.Bottom - $rect.Top
                if ($w -gt 0 -and $h -gt 0) {
                    $bmp = [System.Drawing.Bitmap]::new($w, $h)
                    $g = [System.Drawing.Graphics]::FromImage($bmp)
                    $hdc = $g.GetHdc()
                    # 2 = PW_RENDERFULLCONTENT (captures GPU-rendered windows too)
                    $ok = [Gl2Shot.Win32]::PrintWindow($Hwnd, $hdc, 2)
                    $g.ReleaseHdc($hdc)
                    $g.Dispose()
                    if ($ok) {
                        $bmp.Save($Path, [System.Drawing.Imaging.ImageFormat]::Png)
                        Log "Saved $Path (PrintWindow ${w}x${h})"
                        $bmp.Dispose()
                        return $true
                    }
                    $bmp.Dispose()
                    Log 'PrintWindow returned false'
                }
                else { Log "Bad window rect ${w}x${h}" }
            }
            else { Log 'GetWindowRect failed' }
        }
        catch { Log "PrintWindow capture failed: $($_.Exception.Message)" }
    }
    else { Log 'No window handle for PrintWindow fallback' }

    return $false
}

# ---------------------------------------------------------------- launch ----
$exe = Join-Path $repoRoot 'GL2_Mod_PC\GL2.exe'
if (-not (Test-Path -LiteralPath $exe)) {
    Log "ERROR: not found: $exe"
    exit 1
}
$workDir = Split-Path -Parent $exe

Log "Launching $exe"
$proc = Start-Process -FilePath $exe -WorkingDirectory $workDir -PassThru
Log "Started PID $($proc.Id)"

# Wait until the game creates its main window (or the process dies).
$detected = $false
$deadline = (Get-Date).AddSeconds($WindowTimeoutSec)
while ((Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 500
    try { $proc.Refresh() } catch { break }
    if ($proc.HasExited) {
        Log "Process exited early (code $($proc.ExitCode))"
        break
    }
    if ($proc.MainWindowHandle -ne [IntPtr]::Zero) {
        $detected = $true
        Log "Main window appeared: handle=$($proc.MainWindowHandle) title='$($proc.MainWindowTitle)'"
        break
    }
}
$base = Get-Date
if (-not $detected) {
    Log "WARNING: no main window within $WindowTimeoutSec s"
}

# ------------------------------------------------------------- captures ----
$ok = $false
$lastGood = $null
foreach ($offset in ($CaptureOffsetsSec | Sort-Object)) {
    $waitMs = [int]($offset * 1000 - ((Get-Date) - $base).TotalMilliseconds)
    if ($waitMs -gt 0) { Start-Sleep -Milliseconds $waitMs }

    $hwnd = [IntPtr]::Zero
    try { $proc.Refresh(); $hwnd = $proc.MainWindowHandle } catch {}
    Focus-GameWindow -Hwnd $hwnd

    $name = 'start-screen-{0:D3}s.png' -f $offset
    $path = Join-Path $outDir $name
    if (Capture-ScreenShot -Path $path -Hwnd $hwnd) {
        $ok = $true
        $lastGood = $path
    }
    try {
        Log "  state: exited=$($proc.HasExited) title='$($proc.MainWindowTitle)'"
    } catch {}

    $exited = $false
    try { $exited = $proc.HasExited } catch { $exited = $true }
    if ($exited) {
        Log 'Process exited - stopping further captures'
        break
    }
}

# Diagnostics: every top-level window we can see.
Get-Process -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowTitle } |
    ForEach-Object { Log "Window: '$($_.MainWindowTitle)' [$($_.ProcessName)]" }

# Canonical file = the latest successful capture.
if ($lastGood) {
    Copy-Item -LiteralPath $lastGood -Destination (Join-Path $outDir 'start-screen.png') -Force
    Log "Canonical start-screen.png <= $(Split-Path -Leaf $lastGood)"
}
else {
    Log 'ERROR: no screenshots captured'
}

# -------------------------------------------------------------- cleanup ----
try {
    if ($proc -and -not $proc.HasExited) {
        Stop-Process -Id $proc.Id -Force
        Log 'Stopped GL2'
    }
}
catch { Log "Stop failed: $($_.Exception.Message)" }
Get-Process -Name 'GL2' -ErrorAction SilentlyContinue |
    ForEach-Object { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }

# The game window must have appeared - otherwise the "screenshot" would just
# be the empty desktop and must not be committed as the start screen.
if (-not $detected) { exit 1 }
if (-not $ok) { exit 1 }
exit 0
