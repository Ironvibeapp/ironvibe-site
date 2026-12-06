# Resizes the IronVibe Windows harness window into a phone-portrait canvas.
# Logical size ~390x844 at 96 DPI -> toImage(pixelRatio: 3) yields ~1170x2532.
param(
  [int]$X = 120,
  [int]$Y = 40,
  [int]$W = 390,
  [int]$H = 844
)

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32Shot {
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter, int X, int Y, int cx, int cy, uint uFlags);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}
"@

$proc = Get-Process fitness_app -ErrorAction SilentlyContinue |
  Where-Object { $_.MainWindowHandle -ne 0 } |
  Select-Object -First 1
if (-not $proc) { Write-Output "no fitness_app window yet"; exit 1 }

[Win32Shot]::ShowWindow($proc.MainWindowHandle, 9) | Out-Null  # SW_RESTORE
[Win32Shot]::SetWindowPos($proc.MainWindowHandle, [IntPtr]::Zero, $X, $Y, $W, $H, 0x0040) | Out-Null  # SWP_SHOWWINDOW
Write-Output "resized $($proc.MainWindowHandle) to ${W}x${H}"
