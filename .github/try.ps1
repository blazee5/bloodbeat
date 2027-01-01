param($App, $Library, $Stable, $Renew, $Out)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class Hand {
    [StructLayout(LayoutKind.Sequential)] public struct Keys { public ushort vk, scan; public uint flags, time; public IntPtr extra; }
    [StructLayout(LayoutKind.Sequential)] public struct Mouse { public int dx, dy; public uint data, flags, time; public IntPtr extra; }
    [StructLayout(LayoutKind.Explicit)] public struct Any { [FieldOffset(0)] public Keys k; [FieldOffset(0)] public Mouse m; }
    [StructLayout(LayoutKind.Sequential)] public struct Input { public uint type; public Any any; }
    [StructLayout(LayoutKind.Sequential)] public struct Rect { public int l, t, r, b; }
    [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint n, Input[] i, int size);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr w);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr w, out Rect r);
    [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr w, ref Rect r);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr w, uint m, IntPtr a, IntPtr b);
    static void Send(Input i) { if (SendInput(1, new[] { i }, Marshal.SizeOf(typeof(Input))) != 1) throw new Exception("SendInput " + Marshal.GetLastWin32Error()); }
    public static void Key(ushort scan, bool up) { var i = new Input { type = 1 }; i.any.k.scan = (ushort)(scan & 0xFF); i.any.k.flags = 8u | (scan > 0xFF ? 1u : 0u) | (up ? 2u : 0u); Send(i); }
    public static void Move(int dx, int dy) { var i = new Input(); i.any.m.dx = dx; i.any.m.dy = dy; i.any.m.flags = 1; Send(i); }
    public static void Button(bool up) { var i = new Input(); i.any.m.flags = up ? 4u : 2u; Send(i); }
}
"@
function Press($scan) { [Hand]::Key($scan, $false); Start-Sleep -Milliseconds 40; [Hand]::Key($scan, $true); Start-Sleep -Milliseconds 300 }
function Picture($name) {
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $p = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    [System.Drawing.Graphics]::FromImage($p).CopyFromScreen(0, 0, 0, 0, $p.Size)
    $p.Save("$Out\$name.png")
}
function Click([double]$x, [double]$y) {
    $r = New-Object Hand+Rect; [void][Hand]::GetClientRect($window, [ref]$r); $w = $r.r; $h = $r.b
    $r.l = 0; $r.t = 0; [void][Hand]::ClientToScreen($window, [ref]$r)
    $k = [Math]::Min($w / 1280, $h / 800)
    [void][Hand]::SetCursorPos($r.l + [int]($w / 2 + $x * $k), $r.t + [int]($h / 2 + $y * $k)); Start-Sleep -Milliseconds 150
    [Hand]::Button($false); Start-Sleep -Milliseconds 50; [Hand]::Button($true); Start-Sleep -Milliseconds 400
}
function Open-Game($name, $arguments) {
    $script:game = Start-Process "$App\bloodbeat.exe" -ArgumentList $arguments -PassThru -RedirectStandardError "$Out\$name.txt" -RedirectStandardOutput "$Out\out.txt"
    foreach ($n in 1..60) { Start-Sleep -Milliseconds 100; $told = Get-Content "$env:APPDATA\Bloodbeat\latest.txt" -ErrorAction SilentlyContinue | Select-String "^location:"; if ($told) { $script:newest = $told } }
    $game.Refresh(); $script:window = $game.MainWindowHandle
    "window $window, exited $($game.HasExited)"
    [void][Hand]::SetForegroundWindow($window); Start-Sleep -Milliseconds 500
}
function Close-Game($name) {
    [void][Hand]::PostMessage($window, 0x10, [IntPtr]::Zero, [IntPtr]::Zero); Start-Sleep 6
    "closed $($game.HasExited), code $($game.ExitCode)"
    Get-Content "$Out\$name.txt"
    if (-not $game.HasExited) { $game.Kill(); exit 1 }
}
New-Item -ItemType Directory -Force $Out | Out-Null
$env:SDL_AUDIO_DRIVER = "disk"; $env:SDL_AUDIO_DISK_OUTPUT_FILE = "$Out\ear.raw"; $env:SDL_AUDIO_DEVICE_SAMPLE_FRAMES = "240"
Open-Game "log" "--library", $Library, "--measure"
"the newest release: $newest"
if (-not $newest) { exit 1 }
Picture "1-menu"; Press 0x18; Start-Sleep 1; Picture "1-settings"; Press 0x01; Press 0x1C; Start-Sleep 1; Picture "1-open"; Press 0x1C; Start-Sleep 1; Picture "1-list"
Press 0x3B; Press 0x0F; Press 0x2C; Start-Sleep 1; Picture "2-mods"
Press 0x3B; Press 0x1C; Start-Sleep 1; Picture "2-load"; Start-Sleep 7; Picture "3-auto"
Press 0x01; Start-Sleep 1; Picture "4-pause"; Press 0x01; Start-Sleep 1
Press 0x3B; Press 0x0F; Press 0x2C; Press 0x3B; Press 0x1C; Start-Sleep -Milliseconds 3300
foreach ($n in 1..40) { [Hand]::Move((($n % 5) * 40 - 80), (($n % 3) * 40 - 40)); $k = if ($n % 2) { 0x2C } else { 0x2D }; [Hand]::Key($k, $false); Start-Sleep -Milliseconds 30; [Hand]::Key($k, $true); Start-Sleep -Milliseconds 60 }
Picture "5-hand"
Press 0x01; Press 0x1C; [Hand]::Move(120, -60); Start-Sleep -Milliseconds 300; Picture "5-resume"; Press 0x01
Press 0x57; Start-Sleep 1; Picture "6-full"; Press 0x57
Press 0x58; Start-Sleep 2; Picture "6-still"
if (-not (Get-ChildItem "$env:APPDATA\Bloodbeat\screenshots\*.jpg")) { "no screenshot"; exit 1 }
Copy-Item "$env:APPDATA\Bloodbeat\screenshots\*.jpg" "$Out\6-f12.jpg"
Close-Game "log"

New-Item "HKCU:\Software\Classes\osustable.File.osz\shell\open\command" -Force | Set-Item -Value "`"$Stable\osu!.exe`" `"%1`""
Set-Content "$Stable\osu!.$env:USERNAME.cfg" "BeatmapDirectory = My Maps"
$osz = Get-ChildItem $Stable -Filter *.osz | Sort-Object Name
Open-Game "log2" "--measure", "`"$($osz[0].FullName)`""
Picture "7-stable"
$hold = Start-Process powershell -PassThru -WindowStyle Hidden -ArgumentList "-NoProfile", "-File", "$PSScriptRoot\drag.ps1", "`"$($osz[1].FullName)`""
Start-Sleep 4
[void][Hand]::SetCursorPos(30, 30); Start-Sleep -Milliseconds 300; [Hand]::Button($false); Start-Sleep -Milliseconds 300
foreach ($n in 1..20) { [void][Hand]::SetCursorPos(30 + $n * 20, 30 + $n * 15); Start-Sleep -Milliseconds 30 }
Picture "8-dragging"; [Hand]::Button($true); Start-Sleep 1; Picture "8-dropped"
if (-not $hold.HasExited) { $hold.Kill() }
[void][Hand]::SetForegroundWindow($window); Start-Sleep -Milliseconds 300
Press 0x3B; Press 0x0F; Press 0x2C; Press 0x3B; Press 0x1C; Start-Sleep 8; Picture "9-video"
Press 0x01; Picture "10-video-pause"; Press 0x01
Close-Game "log2"
Open-Game "log4" "--measure", "`"$PSScriptRoot\lanes.osz`""
Picture "12-lanes"; Press 0x1C; Start-Sleep 4
foreach ($n in 1..60) { $k = (0x20, 0x21, 0x24, 0x25)[$n % 4]; [Hand]::Key($k, $false); Start-Sleep -Milliseconds 30; [Hand]::Key($k, $true); Start-Sleep -Milliseconds 30; if ($n -eq 40) { Picture "12-falls" } }
Picture "12-end"
Close-Game "log4"
Open-Game "log3" "--measure"
Press 0x18; Start-Sleep 1; Press 0xE050
foreach ($n in 1..70) { Press 0xE04D; if ($game.HasExited) { "closed at skin $n, code $($game.ExitCode)"; exit 1 }; if ($n % 14 -eq 0) { Picture "11-skin-$n" } }
Close-Game "log3"
$skin = "$Stable\Skins\lanes"; New-Item -ItemType Directory -Force $skin | Out-Null
function Plate($name, $w, $h, $colour) { $b = New-Object System.Drawing.Bitmap $w, $h; [System.Drawing.Graphics]::FromImage($b).Clear([System.Drawing.Color]::FromName($colour)); $b.Save("$skin\$name.png") }
Plate "mania-key1" 60 120 "DimGray"; Plate "mania-key1D" 60 120 "Gold"; Plate "mania-key2" 60 120 "Gray"; Plate "mania-key2D" 60 120 "Gold"
Plate "mania-note1" 60 20 "White"; Plate "mania-note2" 60 40 "DeepSkyBlue"; Plate "mania-stage-left" 12 768 "Gold"; Plate "mania-stage-light" 60 300 "SeaGreen"; Plate "mania-hit0" 120 40 "Red"
Set-Content "$skin\skin.ini" "[General]", "Version: 2.5", "[Mania]", "Keys: 4", "ColumnWidth: 45,60,60,45", "Colour1: 60,0,0,255"
foreach ($look in "lanes", "Blood (built in)") {
    $settings = "$env:APPDATA\Bloodbeat\settings.json"
    $told = [IO.File]::ReadAllText($settings) -replace '"skin":"(\\.|[^"\\])*"', "`"skin`":`"$look`"" -replace '"style":\d', '"style":1'
    if (-not $told.Contains("`"skin`":`"$look`"")) { "no skin in the settings"; exit 1 }
    [IO.File]::WriteAllText($settings, $told)
    Open-Game "log5" "--measure", "$PSScriptRoot\lanes.osz"
    Picture "13-select-$($look.Split(' ')[0])"; Press 0x1C; Start-Sleep 4
    foreach ($n in 1..40) { $k = (0x20, 0x21, 0x24, 0x25)[$n % 4]; [Hand]::Key($k, $false); Start-Sleep -Milliseconds 30; [Hand]::Key($k, $true); Start-Sleep -Milliseconds 30 }
    Picture "13-$($look.Split(' ')[0])"; Press 0x01; Start-Sleep 1; Picture "13-pause-$($look.Split(' ')[0])"
    Close-Game "log5"
}
$hub = Start-Process python -PassThru -WindowStyle Hidden -ArgumentList "$PSScriptRoot\hub.py", "$Renew\hub", "9.0.1"
foreach ($n in 1..60) { try { if ((Invoke-WebRequest "http://127.0.0.1:8123/releases/download/v9.0.1/update.txt" -TimeoutSec 2).StatusCode -eq 200) { break } } catch { Start-Sleep -Milliseconds 500 } }
Copy-Item -Recurse $App "$Renew\my app"; $App = "$Renew\my app"; Copy-Item "$Renew\9.0.0.exe" "$App\bloodbeat.exe"
$settings = "$env:APPDATA\Bloodbeat\settings.json"
[IO.File]::WriteAllText($settings, ([IO.File]::ReadAllText($settings) -replace '"style":\d', '"style":0'))
function Get-Told { (& "$App\bloodbeat.exe" --version | Out-String).Trim() }
function Get-Spare { Get-ChildItem $App | Where-Object { $_.Name -match '\.(old|new)$' } }
function Get-Behind { Get-ChildItem "$Renew\bloodbeat-windows-x64" | Where-Object { (Get-FileHash $_.FullName).Hash -ne (Get-FileHash "$App\$($_.Name)" -ErrorAction SilentlyContinue).Hash } | ForEach-Object Name }
function Give-Up { Get-Process bloodbeat -ErrorAction SilentlyContinue | Stop-Process -Force; $hub.Kill(); Start-Sleep 1; exit 1 }
function Click-Notice { $r = New-Object Hand+Rect; [void][Hand]::GetClientRect($window, [ref]$r); $k = [Math]::Min($r.r / 1280, $r.b / 800); Click 0 ($r.b / 2 / $k - 34) }
"before: $(Get-Told)"
Open-Game "log6" "--library", $Library; Start-Sleep 3; Picture "14-ready"
$busy = [IO.File]::Open("$App\swscale-10.dll", "Open", "Read", "Read")
Click-Notice; Start-Sleep 5; Picture "14-busy"
$tried = Test-Path "$env:APPDATA\Bloodbeat\update\fresh\*\bloodbeat-windows-x64\bloodbeat.exe"
"with a busy file: $(Get-Told), tried $tried, exited $($game.HasExited), spare files: $(Get-Spare), still old: $(Get-Behind)"
$busy.Close()
if (-not $tried -or $game.HasExited -or (Get-Told) -ne "bloodbeat 9.0.0" -or (Get-Spare)) { Give-Up }
Close-Game "log6"
Open-Game "log7" "--library", $Library; Start-Sleep 3; Click-Notice
foreach ($n in 1..40) { if ($game.HasExited) { break }; Start-Sleep -Milliseconds 250 }
Start-Sleep 5; Picture "15-renewed"
$next = Get-Process bloodbeat -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $game.Id }
"after: $(Get-Told), exited $($game.HasExited), code $($game.ExitCode), running again: $($next.Path), spare files: $(Get-Spare), still old: $(Get-Behind), left: $(Get-ChildItem "$env:APPDATA\Bloodbeat\update" -ErrorAction SilentlyContinue), in front: $([Hand]::GetForegroundWindow() -eq $next.MainWindowHandle)"
if (-not $next -or (Get-Told) -ne "bloodbeat 9.0.1" -or (Get-Spare) -or (Get-Behind)) { Give-Up }
$game = $next; $window = $next.MainWindowHandle
[void][Hand]::PostMessage($window, 0x10, [IntPtr]::Zero, [IntPtr]::Zero); Start-Sleep 6; "closed $($next.HasExited)"
$hub.Kill()
Get-ChildItem -Recurse "$env:APPDATA\Bloodbeat" -ErrorAction SilentlyContinue | Select-Object FullName, Length | Format-Table -AutoSize | Out-String -Width 200
