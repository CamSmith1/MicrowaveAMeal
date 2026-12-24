# Builds one test place per part, plays them side by side in new Studio windows, saves screenshots and
# prints results. Only the Studio processes started here are closed afterwards.
# One part only: -Parts extras. Two players at once: -Parts duo, which needs about 5 GB of free memory.
param([string]$OutDir = "$env:TEMP\microwave-playtest", [int]$TimeoutSeconds = 580, [string[]]$Parts = @('loop', 'extras', 'rolls', 'trouble', 'look'))
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
New-Item -ItemType Directory -Force $OutDir | Out-Null
Get-ChildItem $OutDir -Filter *.png | Remove-Item
# Each part gets a copy of the test project with absolute paths and its own name in an attribute.
$template = [IO.File]::ReadAllText((Join-Path $root 'test.project.json')).Replace('"$path": "', '"$path": "' + $root.Replace('\', '/') + '/')
$runs = foreach ($part in $Parts) {
  $project = Join-Path $OutDir "$part.project.json"
  [IO.File]::WriteAllText($project, $template.Replace('"MicrowaveMealTest": true', '"MicrowaveMealTest": true, "PlaytestPart": "' + $part + '"'))
  $place = Join-Path $OutDir "playtest-$part.rbxl"
  & rojo build $project -o $place | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "rojo build failed for $part" }
  [pscustomobject]@{ Part = $part; Place = $place; Proc = $null; Log = $null; Seen = 0; Done = $false }
}
function Read-Log($path) {
  $s = [IO.File]::Open($path, 'Open', 'Read', 'ReadWrite'); $r = New-Object IO.StreamReader $s
  try { $r.ReadToEnd() -split "`n" } finally { $r.Close() }
}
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
try {
  Copy-Item (Join-Path $PSScriptRoot 'RunPlaytestPlugin.lua') $plugin -Force
  $started = Get-Date
  foreach ($run in $runs) {
    $arguments = "`"$($run.Place)`""
    if ($run.Part -eq 'duo') {
      # A server without an editor window, which starts two players itself. What it opens is Studio's own copy for local servers.
      Copy-Item $run.Place "$env:LOCALAPPDATA\Roblox\server.rbxl" -Force
      $arguments = "-task StartServer -localProjectFile `"$($run.Place.Replace('\', '/'))`" -placeId 0 -universeId 0 -placeVersion 0 -creatorId 0 -creatorType 0 -port 0 -numTestServerPlayersUponStartup 2"
    }
    $run.Proc = Start-Process $studio.FullName -ArgumentList $arguments -PassThru
  }
  $deadline = $started.AddSeconds($TimeoutSeconds)
  while (($runs | Where-Object { -not $_.Done -and -not $_.Proc.HasExited }) -and (Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 300
    foreach ($run in $runs | Where-Object { -not $_.Done }) {
      if (-not $run.Log) {
        # A Studio log names the place it opened, which tells the windows apart.
        $mark = [regex]::Escape("playtest-$($run.Part).rbxl")
        $run.Log = Get-ChildItem "$env:LOCALAPPDATA\Roblox\logs\*Studio*.log" | Where-Object { $_.CreationTime -ge $started -and ((Read-Log $_.FullName) -match $mark) } | Select-Object -First 1 -ExpandProperty FullName
        if (-not $run.Log) { continue }
      }
      $lines = @(Read-Log $run.Log | Where-Object { $_ -match '\[PLAYTEST\]' })
      for (; $run.Seen -lt $lines.Count; $run.Seen++) {
        $line = ($lines[$run.Seen] -replace '^.*?\[PLAYTEST\]', "[$($run.Part)]").Trim()
        $line
        if ($line -cmatch 'SHOT (\w+)') { $run.Proc.Refresh(); [Shot]::Save($run.Proc.MainWindowHandle, (Join-Path $OutDir "$($Matches[1]).png")) }
        if ($line -cmatch 'FINISHED' -or ($run.Part -eq 'duo' -and $line -cmatch 'DONE ')) { $run.Done = $true }
      }
    }
  }
  foreach ($run in $runs) {
    if (-not $run.Done) { "[$($run.Part)] FAIL did not finish"; $run.Proc.Refresh(); if (-not $run.Proc.HasExited) { [Shot]::Save($run.Proc.MainWindowHandle, (Join-Path $OutDir "timeout-$($run.Part).png")) } }
    "--- $($run.Part): warnings and errors during play"
    if (-not $run.Log) { continue }
    $playing = $run.Part -eq 'duo'
    Read-Log $run.Log |
      ForEach-Object { if ($_ -match 'initiatePlaySolo') { $playing = $true }; if ($playing) { $_ } } |
      Where-Object { $_ -match '(Error|Warning) \[FLog::(Output|Creator)|\[Images\]' -and $_ -notmatch 'PLAYTEST|telemetry|Hello |203785492|Wrap-deformer|leaving' } | Select-Object -First 30
  }
} finally {
  if (Test-Path $plugin) { Remove-Item $plugin }
  foreach ($run in $runs) {
    if ($run.Proc -and -not $run.Proc.HasExited) { Stop-Process -Id $run.Proc.Id -Force }
    # The two players are windows of their own.
    Get-CimInstance Win32_Process -Filter "Name='RobloxStudioBeta.exe'" | Where-Object { $_.CommandLine -like "*playtest-$($run.Part).rbxl*" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
  }
}
