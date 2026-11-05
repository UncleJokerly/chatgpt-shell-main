# 截图 chatgpt-shell 的主窗口，用于肉眼确认 WebView2 里到底渲染了什么。
# 用法：powershell -NoProfile -ExecutionPolicy Bypass -File scripts/capture-window.ps1 [-Out <png路径>]
#
# 窗口句柄不能用 Get-Process.MainWindowHandle（主窗口隐藏后它会改指到进程里另一个顶层窗口），
# 这里自己 EnumWindows 按 pid 过滤，取“可见且有标题”的那个。

param([string]$Out = "$PSScriptRoot\..\capture.png")

Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public class WinCap {
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  public delegate bool EnumProc(IntPtr h, IntPtr l);

  public static List<string> Find(uint target) {
    List<string> hits = new List<string>();
    EnumProc proc = delegate(IntPtr h, IntPtr l) {
      uint pid;
      GetWindowThreadProcessId(h, out pid);
      if (pid == target && IsWindowVisible(h)) {
        StringBuilder sb = new StringBuilder(512);
        GetWindowText(h, sb, 512);
        if (sb.Length > 0) {
          RECT r; GetWindowRect(h, out r);
          hits.Add(string.Format("{0}|{1}|{2}|{3}|{4}|{5}",
            (long)h, sb, r.Left, r.Top, r.Right, r.Bottom));
        }
      }
      return true;
    };
    EnumWindows(proc, IntPtr.Zero);
    return hits;
  }
}
"@

$procs = Get-Process chatgpt-shell -ErrorAction SilentlyContinue
if (-not $procs) { Write-Output "NO_PROCESS"; exit }

$full = $Out
if (-not [System.IO.Path]::IsPathRooted($full)) { $full = Join-Path (Get-Location) $full }

foreach ($p in $procs) {
  foreach ($line in [WinCap]::Find([uint32]$p.Id)) {
    $parts = $line.Split('|')
    $hwnd = [IntPtr]([int64]$parts[0])
    $title = $parts[1]
    $l = [int]$parts[2]; $t = [int]$parts[3]; $r = [int]$parts[4]; $b = [int]$parts[5]
    $w = $r - $l; $h = $b - $t
    Write-Output ("hwnd={0} rect={1}x{2} at({3},{4}) title=[{5}]" -f $hwnd, $w, $h, $l, $t, $title)
    if ($w -le 0 -or $h -le 0) { continue }
    $bmp = New-Object System.Drawing.Bitmap($w, $h)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($l, $t, 0, 0, (New-Object System.Drawing.Size($w, $h)))
    $file = "{0}_{1}.png" -f $full.TrimEnd('.png'), $hwnd
    $bmp.Save($file, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Output ("  saved: " + $file)
  }
}
