# 全局热键回归测试：注入一次 Alt+X，比较 chatgpt-shell 主窗口的 IsWindowVisible 前后变化。
# 用法：powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-hotkey.ps1
#
# 判据：RegisterHotKey 注册的全局热键对 SendInput/keybd_event 注入的合成按键同样响应，
# 所以这里注入等价于真人按键；若前后状态没翻转，说明热键没注册成功或被别的程序抢占。

Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public class HotKeyTest {
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  public delegate bool EnumProc(IntPtr h, IntPtr l);

  const uint KEYUP = 0x0002;

  // Inject Alt+<letter>. Keep this here-string ASCII-only: Windows PowerShell 5.1
  // reads .ps1 as ANSI unless the file has a BOM, so Chinese inside the C# source
  // arrives as illegal characters and Add-Type fails to compile.
  public static void TapAlt(char letter) {
    byte vk = (byte)Char.ToUpper(letter);
    keybd_event(0x12, 0, 0, UIntPtr.Zero);   // VK_MENU
    keybd_event(vk, 0, 0, UIntPtr.Zero);
    keybd_event(vk, 0, KEYUP, UIntPtr.Zero);
    keybd_event(0x12, 0, KEYUP, UIntPtr.Zero);
  }

  // State of top-level windows of $pid whose title equals wantTitle.
  public static List<string> State(uint target, string wantTitle) {
    List<string> hits = new List<string>();
    EnumProc proc = delegate(IntPtr h, IntPtr l) {
      uint pid;
      GetWindowThreadProcessId(h, out pid);
      if (pid == target) {
        StringBuilder sb = new StringBuilder(512);
        GetWindowText(h, sb, 512);
        if (sb.ToString() == wantTitle) {
          hits.Add(string.Format("hwnd={0} visible={1}", h, IsWindowVisible(h)));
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

foreach ($p in $procs) {
  Write-Output ("pid=" + $p.Id)
  Write-Output ("before : " + (([HotKeyTest]::State([uint32]$p.Id, "ChatGPT")) -join ", "))
  [HotKeyTest]::TapAlt('X')
  Start-Sleep -Milliseconds 900
  Write-Output ("after1 : " + (([HotKeyTest]::State([uint32]$p.Id, "ChatGPT")) -join ", "))
  [HotKeyTest]::TapAlt('X')
  Start-Sleep -Milliseconds 900
  Write-Output ("after2 : " + (([HotKeyTest]::State([uint32]$p.Id, "ChatGPT")) -join ", "))
}
