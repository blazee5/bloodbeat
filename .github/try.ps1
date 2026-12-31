param($App, $Library, $Stable, $Out)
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
    $script:game = Start-Process "$App\bloosu.exe" -ArgumentList $arguments -PassThru -RedirectStandardError "$Out\$name.txt" -RedirectStandardOutput "$Out\out.txt"
    Start-Sleep 6
    $game.Refresh(); $script:window = $game.MainWindowHandle
    "window $window, exited $($game.HasExited)"
    [void][Hand]::SetForegroundWindow($window); Start-Sleep -Milliseconds 500
}
function Close-Game($name) {
    [void][Hand]::PostMessage($window, 0x10, [IntPtr]::Zero, [IntPtr]::Zero); Start-Sleep 3
    "closed $($game.HasExited), code $($game.ExitCode)"
    Get-Content "$Out\$name.txt"
    if (-not $game.HasExited) { $game.Kill(); exit 1 }
}
New-Item -ItemType Directory -Force $Out | Out-Null
$env:SDL_AUDIO_DRIVER = "disk"; $env:SDL_AUDIO_DISK_OUTPUT_FILE = "$Out\ear.raw"; $env:SDL_AUDIO_DEVICE_SAMPLE_FRAMES = "240"
Open-Game "log" "--library", $Library, "--measure"
Picture "1-menu"; Press 0x18; Start-Sleep 1; Picture "1-settings"; Press 0x01; Press 0x1C; Start-Sleep 1; Picture "1-open"; Press 0x1C; Start-Sleep 1; Picture "1-list"
Press 0x0F; Press 0x2C; Start-Sleep 1; Picture "2-mods"
Press 0x0F; Press 0x1C; Start-Sleep 1; Picture "2-load"; Start-Sleep 7; Picture "3-auto"
Press 0x01; Start-Sleep 1; Picture "4-pause"; Press 0x01; Start-Sleep 1
Press 0x0F; Press 0x2C; Press 0x0F; Press 0x1C; Start-Sleep -Milliseconds 3300
foreach ($n in 1..40) { [Hand]::Move((($n % 5) * 40 - 80), (($n % 3) * 40 - 40)); $k = if ($n % 2) { 0x2C } else { 0x2D }; [Hand]::Key($k, $false); Start-Sleep -Milliseconds 30; [Hand]::Key($k, $true); Start-Sleep -Milliseconds 60 }
Picture "5-hand"
Press 0x01; Press 0x1C; [Hand]::Move(120, -60); Start-Sleep -Milliseconds 300; Picture "5-resume"; Press 0x01
Press 0x57; Start-Sleep 1; Picture "6-full"; Press 0x57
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
Press 0x0F; Press 0x2C; Press 0x0F; Press 0x1C; Start-Sleep 8; Picture "9-video"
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
    $settings = "$env:APPDATA\Bloosu\settings.json"
    $told = [IO.File]::ReadAllText($settings) -replace '"skin":"(\\.|[^"\\])*"', "`"skin`":`"$look`"" -replace '"style":\d', '"style":1'
    if (-not $told.Contains("`"skin`":`"$look`"")) { "no skin in the settings"; exit 1 }
    [IO.File]::WriteAllText($settings, $told)
    Open-Game "log5" "--measure", "$PSScriptRoot\lanes.osz"
    Picture "13-select-$($look.Split(' ')[0])"; Press 0x1C; Start-Sleep 4
    foreach ($n in 1..40) { $k = (0x20, 0x21, 0x24, 0x25)[$n % 4]; [Hand]::Key($k, $false); Start-Sleep -Milliseconds 30; [Hand]::Key($k, $true); Start-Sleep -Milliseconds 30 }
    Picture "13-$($look.Split(' ')[0])"; Press 0x01; Start-Sleep 1; Picture "13-pause-$($look.Split(' ')[0])"
    Close-Game "log5"
}
Get-ChildItem -Recurse "$env:APPDATA\Bloosu" -ErrorAction SilentlyContinue | Select-Object FullName, Length | Format-Table -AutoSize | Out-String -Width 200
