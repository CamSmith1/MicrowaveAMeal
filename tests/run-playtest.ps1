# Builds the test place, plays it in a new Studio window, saves screenshots and prints results.
# Only the Studio process started here is closed afterwards.
param([string]$OutDir = "$env:TEMP\microwave-playtest", [int]$TimeoutSeconds = 240)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
New-Item -ItemType Directory -Force $OutDir | Out-Null
Get-ChildItem $OutDir -Filter *.png | Remove-Item
$place = Join-Path $OutDir 'playtest.rbxl'
& rojo build (Join-Path $root 'test.project.json') -o $place
$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" | Sort-Object LastWriteTime | Select-Object -Last 1
$plugin = "$env:LOCALAPPDATA\Roblox\Plugins\MicrowaveMealPlaytest.lua"
Add-Type -ReferencedAssemblies System.Drawing @'
using System; using System.Drawing; using System.Runtime.InteropServices;
public static class Shot {
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Rt, B; }
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
  public static void Save(IntPtr h, string p) {
    if (IsIconic(h)) { ShowWindow(h, 4); System.Threading.Thread.Sleep(700); }
    R r; GetWindowRect(h, out r); if (r.Rt - r.L < 50) return;
    using (var b = new Bitmap(r.Rt - r.L, r.B - r.T)) { using (var g = Graphics.FromImage(b)) { var d = g.GetHdc(); PrintWindow(h, d, 2); g.ReleaseHdc(d); } b.Save(p); }
  }
}
'@
$proc = $null
try {
  Copy-Item (Join-Path $PSScriptRoot 'RunPlaytestPlugin.lua') $plugin -Force
  $started = Get-Date
  $proc = Start-Process $studio.FullName -ArgumentList "`"$place`"" -PassThru
  $seen = 0; $log = $null; $deadline = (Get-Date).AddSeconds($TimeoutSeconds); $done = $false
  while (-not $done -and (Get-Date) -lt $deadline -and -not $proc.HasExited) {
    Start-Sleep -Milliseconds 300
    $logs = Get-ChildItem "$env:LOCALAPPDATA\Roblox\logs\*Studio*.log" | Where-Object { $_.CreationTime -ge $started }
    $lines = @($logs | ForEach-Object { $s = [IO.File]::Open($_.FullName, 'Open', 'Read', 'ReadWrite'); $r = New-Object IO.StreamReader $s; $r.ReadToEnd() -split "`n"; $r.Close() } | Where-Object { $_ -match '\[PLAYTEST\]' })
    for (; $seen -lt $lines.Count; $seen++) {
      $line = $lines[$seen] -replace '^.*?\[PLAYTEST\]', '[PLAYTEST]'
      $line.Trim()
      if ($line -match 'SHOT (\w+)') { $proc.Refresh(); [Shot]::Save($proc.MainWindowHandle, (Join-Path $OutDir "$($Matches[1]).png")) }
      if ($line -match 'FINISHED') { $done = $true }
    }
  }
  if (-not $done) { "Playtest did not finish"; $proc.Refresh(); [Shot]::Save($proc.MainWindowHandle, (Join-Path $OutDir 'timeout.png')) }
  '--- warnings and errors during play'
  $playing = $false
  $logs | ForEach-Object { $s = [IO.File]::Open($_.FullName, 'Open', 'Read', 'ReadWrite'); $r = New-Object IO.StreamReader $s; $r.ReadToEnd() -split "`n"; $r.Close() } |
    ForEach-Object { if ($_ -match 'initiatePlaySolo') { $playing = $true }; if ($playing) { $_ } } |
    Where-Object { $_ -match '(Error|Warning) \[FLog::(Output|Creator)|\[Images\]' -and $_ -notmatch 'PLAYTEST|telemetry|Hello |203785492|Wrap-deformer|leaving' } | Select-Object -First 30
} finally {
  if (Test-Path $plugin) { Remove-Item $plugin }
  if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force }
}
