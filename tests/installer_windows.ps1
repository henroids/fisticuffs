# Fisticuffs Setup on a real Windows (Windows PowerShell 5.1), with a stand-in for wsl.exe that
# prints what a real run prints. Run by .github/workflows/installer.yml, which draws every state
# into its log: gh run view <id> --log > run.log, python3 tests/installer_pictures.py run.log <folder>
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$area = Join-Path $env:TEMP "Setup [1] & 'co'"
[void][IO.Directory]::CreateDirectory($area)
$setup = Join-Path $area 'Fisticuffs-Setup.cmd'
[IO.File]::Copy((Join-Path $root 'Fisticuffs-Setup.cmd'), $setup, $true)

# --- As a double-click starts it: does the window come up?
$start = New-Object Diagnostics.ProcessStartInfo $setup -Property @{ UseShellExecute = $true; WorkingDirectory = $area }
[void][Diagnostics.Process]::Start($start)
$shown = $null
for ($i = 0; $i -lt 120 -and -not $shown; $i++) {
    Start-Sleep -Milliseconds 500
    $shown = Get-Process powershell | Where-Object { $_.MainWindowTitle -like 'Fisticuffs Setup*' }
}
if (-not $shown) { throw 'The window did not open' }
Start-Sleep 3
if ($shown.HasExited) { throw 'The window closed again' }
[void]$shown.CloseMainWindow()
if (-not $shown.WaitForExit(15000)) { $shown.Kill(); throw 'The window does not close' }
'ok      it opens with a double-click, from a folder with a difficult name'

# --- The same code, with a stand-in for WSL
$fake = Join-Path $area 'wsl.exe'
Add-Type -OutputType ConsoleApplication -OutputAssembly "$env:TEMP\fake-wsl.exe" -TypeDefinition @'
using System; using System.IO; using System.Text; using System.Threading;
class Fake {
    static void Main(string[] a) {
        string all = string.Join(" ", a), mode = File.ReadAllText("mode.txt").Trim();
        if (all == "-l -q") {
            if (mode == "nothing" || mode == "windows") Environment.Exit(1);
            byte[] names = Encoding.Unicode.GetBytes("Ubuntu\r\ndocker-desktop\r\nUbuntu-24.04\r\n");
            Console.OpenStandardOutput().Write(names, 0, names.Length); return;
        }
        if (all == "--status") Environment.Exit(mode == "nothing" ? 50 : 0);
        if (all.EndsWith("probe")) {
            if (mode == "virtual") { byte[] t = Encoding.Unicode.GetBytes("Error: 0x80370102\r\n"); Console.OpenStandardOutput().Write(t, 0, t.Length); Environment.Exit(1); }
            Console.WriteLine("##VERSION " + (all.Contains("24.04") ? "24.04" : "22.04") + "\n##USER sam" + (mode == "again" ? "\n##GAME" : "")); return;
        }
        if (all.EndsWith("stop")) { File.WriteAllText("stop.txt", ""); return; }
        if (!all.EndsWith("make")) Environment.Exit(9);
        Console.WriteLine("##STEP 1\n##PERCENT 100\n##STEP 2");
        if (mode == "wrong") { Console.WriteLine("##STOP This disc image is another version of the game. Only Fight Night Champion (USA, Europe), the disc version, works."); Environment.Exit(1); }
        if (mode == "crash") { Console.WriteLine("something"); Environment.Exit(3); }
        Console.WriteLine("##DISC\n##UPDATE\n##PERCENT 100\n##STEP 3\n=== [10:00:00] 3/5 Recompiled game code ===");
        for (int i = 1; i <= 900; i++) Console.WriteLine("[" + i + "/1450] Building CXX object");
        Console.WriteLine("##PERCENT 62");
        if (mode == "slow") { while (!File.Exists("stop.txt")) Thread.Sleep(50); Environment.Exit(143); }
        string folder = File.ReadAllLines("job.txt")[3];
        File.WriteAllText(Path.Combine(folder, "Fisticuffs-game.zip"), "pack");
        Console.WriteLine("##STEP 4\n##STEP 5\n##STEP 6\n##PERCENT 35" + (mode == "missing" ? "\n##MISSING driver" : "") + "\n##DONE");
    }
}
'@
[IO.File]::Copy("$env:TEMP\fake-wsl.exe", $fake, $true)

$env:FNC_SETUP_TEST = '1'
$text = [IO.File]::ReadAllText($setup)
. ([ScriptBlock]::Create($text.Substring($text.IndexOf('#' + ':window'))))
$Wsl = $fake
$Result = Join-Path $area 'Fisticuffs for your device'
$Downloads = $area
$notes = New-Object Collections.ArrayList
$opened = New-Object Collections.ArrayList
$answer = $true
$picked = ''
function Show-Note([string]$text) { [void]$notes.Add($text) }
function Read-YesNo([string]$text) { [void]$notes.Add($text); $answer }
function Read-File([string]$title, [string]$filter) { $picked }
function Start-Process([string]$program, [string]$with) { [void]$opened.Add("$program $with") }

function Wait-For([string]$what, [scriptblock]$until) {
    $end = [DateTime]::Now.AddSeconds(30)
    while (-not (& $until)) {
        if ([DateTime]::Now -gt $end) { throw "Waited in vain for: $what (phase $($State.Phase), $($State.Reason), $($LogLines -join ' / '))" }
        Step-Jobs
        Step-Mover
        $Window.Dispatcher.Invoke([Action] {}, [Windows.Threading.DispatcherPriority]::Background)
        Start-Sleep -Milliseconds 20
    }
}
function Push-Button($button) {
    if (-not $button.IsEnabled) { throw "This button is off: $($button.Content)" }
    $button.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
}
function Test-That([string]$what, [bool]$true_) { if (-not $true_) { throw "Wrong: $what (phase $($State.Phase))" } }
function Set-Mode([string]$mode) {
    [IO.File]::WriteAllText((Join-Path $WorkFolder 'mode.txt'), $mode)
    [IO.File]::Delete((Join-Path $WorkFolder 'stop.txt'))
}
function Save-Picture([string]$name) {
    $Window.UpdateLayout()
    $Window.Dispatcher.Invoke([Action] {}, [Windows.Threading.DispatcherPriority]::ApplicationIdle)
    $content = $Window.Content
    $bitmap = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$content.ActualWidth), ([int]$content.ActualHeight), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $bitmap.Render($content)
    $encoder = New-Object Windows.Media.Imaging.JpegBitmapEncoder -Property @{ QualityLevel = 88 }
    $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
    $memory = New-Object IO.MemoryStream
    $encoder.Save($memory)
    "PICTURE $name"
    [regex]::Matches([Convert]::ToBase64String($memory.ToArray()), '.{1,4000}') | ForEach-Object { "DATA $($_.Value)" }
    'PICTURE END'
}
function New-Disc([string]$name) {
    $path = Join-Path $area $name
    $bytes = New-Object byte[] 200000
    [Text.Encoding]::ASCII.GetBytes('MICROSOFT*XBOX*MEDIA').CopyTo($bytes, 0x10000)
    [IO.File]::WriteAllBytes($path, $bytes)
    $path
}

$Window.Left = 0
$Window.Top = 0
$Window.Show()
$State.Disc = ''
$State.Update = ''

Set-Mode 'nothing'
Find-Ubuntu
Wait-For 'no WSL' { $State.Phase -eq 'noWindowsPart' }
Save-Picture '01 no WSL'
Test-That 'it has the logo' ($Window.Icon.PixelWidth -eq 192)
Set-Mode 'windows'
Find-Ubuntu
Wait-For 'no Ubuntu' { $State.Phase -eq 'noUbuntu' }
Save-Picture '02 no Ubuntu'
Set-Mode 'virtual'
Find-Ubuntu
Wait-For 'no virtualization' { $State.Phase -eq 'broken' }
Test-That 'it names the BIOS' ($State.Reason -like '*BIOS*')
Save-Picture '03 virtualization off'
'ok      a PC without WSL, without Ubuntu, and with virtualization off'

Set-Mode 'fine'
Find-Ubuntu
Wait-For 'Ubuntu' { $State.Phase -eq 'files' }
Test-That 'the right Ubuntu' ($State.Distro -eq 'Ubuntu-24.04' -and $State.User -eq 'sam')
Test-That 'nothing to start yet' (-not $Ui.MainButton.IsEnabled)
Save-Picture '04 no files'
$wrong = Join-Path $area 'wrong.iso'
[IO.File]::WriteAllBytes($wrong, (New-Object byte[] 200000))
Set-Disc $wrong
Set-Update $wrong
Test-That 'both refused' ($notes.Count -eq 2 -and -not $State.Disc -and -not $State.Update)
$disc = New-Disc "Fight Night [disc] & 'more'.iso"
$zipPath = Join-Path $area 'FightNightChampion_TU2.zip'
[IO.File]::Delete($zipPath)
$zip = [IO.Compression.ZipFile]::Open($zipPath, 'Create')
$inside = $zip.CreateEntry("a/$UpdateName").Open()
$inside.WriteByte(1)
$inside.Dispose()
$zip.Dispose()
$other = Join-Path $area 'another.zip'
[IO.File]::Delete($other)
[IO.Compression.ZipFile]::Open($other, 'Create').Dispose()
$update = Find-Update
Test-That 'the update is found' ([IO.Path]::GetFileName($update) -eq [IO.Path]::GetFileName($zipPath))
Set-Disc $disc
Set-Update $update
Save-Picture '05 ready'
'ok      wrong files are refused, title update 2 is found'

$GigabytesNeeded = 1000000
$answer = $false
Push-Button $Ui.MainButton
Test-That 'it asks about the disc image' ($State.Phase -eq 'asking')
Save-Picture '06 the question'
Push-Button $Ui.CopyChoice
Test-That 'a full drive' ($State.Phase -eq 'files' -and $notes[$notes.Count - 1] -like '*GB free*')
$GigabytesNeeded = 0
$answer = $true

Set-Mode 'slow'
Push-Button $Ui.MainButton
Push-Button $Ui.CopyChoice
Wait-For 'work' { $State.Round -eq 3 -and $State.Percent -eq 62 }
Test-That 'the gloves fill with the work' ($Gloves.Disc.Lit -eq [Math]::Floor($Gloves.Disc.Bulbs.Count * 0.317) -and $Gloves.Update.Lit -eq $Gloves.Disc.Lit)
Test-That 'counting lines are one line' (@($LogLines | Where-Object { $_ -like '`[*Building*' }).Count -eq 1)
Test-That 'the job' (([IO.File]::ReadAllLines((Join-Path $WorkFolder 'job.txt')) -join '|') -ceq "sam|$disc|$update|$Result")
Save-Picture '07 at work'
Push-Button $Ui.LogButton
Save-Picture '08 the log'
Push-Button $Ui.LogButton
Push-Button $Ui.MainButton
Wait-For 'the stop' { $State.Phase -eq 'stopped' }
Save-Picture '09 stopped'
$State.Round = 5
$State.Percent = 80
Update-Window
Save-Picture '09b nearly done'
'ok      at work, the log and stopping'

foreach ($way in 'copy', 'move', 'none') {
    Set-Mode 'fine'
    if ([IO.Directory]::Exists($Result)) { [IO.Directory]::Delete($Result, $true) }
    $disc = New-Disc "Fight Night [disc] & 'more'.iso"
    Set-Disc $disc
    Push-Button $Ui.MainButton
    Push-Button $Ui["$($way.Substring(0, 1).ToUpper() + $way.Substring(1))Choice"]
    Wait-For "the end ($way)" { $State.Phase -eq 'done' }
    $there = [IO.File]::Exists((Join-Path $Result ([IO.Path]::GetFileName($disc))))
    Test-That "$way, the folder" ($there -eq ($way -ne 'none'))
    Test-That "$way, the player's file" ([IO.File]::Exists($disc) -eq ($way -ne 'move'))
    Test-That "$way, no trouble" (-not $State.Reason)
    if ($way -eq 'move') { Test-That 'it knows the new place' ($State.Disc -like "$Result*".Replace('[', '`[')) }
    Test-That "$way, full gloves" ($Gloves.Disc.Lit -eq $Gloves.Disc.Bulbs.Count)
    if ($way -eq 'copy') {
        Save-Picture '10 done'
        Push-Button $Ui.MainButton
        Test-That 'the folder opens' ($opened[0] -like 'explorer.exe*Fisticuffs for your device*')
    }
    $State.Phase = 'files'
    Update-Window
}
'ok      the disc image is copied, moved or left out'

# To another drive, as far as the code can tell: the long way of the copy.
$far = [ScriptBlock]::Create($MoverScript.ToString().Replace('[IO.Path]::GetPathRoot($from) -eq [IO.Path]::GetPathRoot($to)', '$false'))
foreach ($way in 'copy', 'move') {
    $disc = New-Disc 'far.iso'
    $target = Join-Path $Result 'far.iso'
    [IO.File]::Delete($target)
    & $far $disc $target $way
    Test-That "$way to another drive" ((New-Object IO.FileInfo $target).Length -eq 200000 -and [IO.File]::Exists($disc) -eq ($way -eq 'copy') -and -not [IO.File]::Exists("$target.part"))
}
# A file that is in use can't be read: nothing may be lost.
$disc = New-Disc 'locked.iso'
Set-Disc $disc
$State.DiscPlace = 'move'
$here = $MoverScript
foreach ($MoverScript in $here, $far) {
    $State.Reason = ''
    $State.Phase = 'working'
    $held = New-Object IO.FileStream ($disc, 'Open', 'Read', 'None')
    Start-Mover
    Wait-For 'the refused move' { $State.Phase -eq 'done' }
    $held.Dispose()
    Test-That 'it stays and says so' ([IO.File]::Exists($disc) -and $State.Reason -like '*still where it was*')
}
# Not enough space, or the other drive is gone, halfway: the target can't be written.
$State.Reason = ''
$State.Phase = 'working'
$Result = Join-Path $area 'not there'
Start-Mover
Wait-For 'the failed copy' { $State.Phase -eq 'done' }
Test-That 'the original is safe' ([IO.File]::Exists($disc) -and $State.Reason -like '*still where it was*')
$Result = Join-Path $area 'Fisticuffs for your device'
$MoverScript = $here
Save-Picture '11 done, without the disc image'
'ok      to another drive, and a disc image that is in use'

foreach ($mode in 'wrong', 'crash') {
    Set-Mode $mode
    $State.Phase = 'files'
    Update-Window
    Push-Button $Ui.MainButton
    Push-Button $Ui.NoneChoice
    Wait-For "failure ($mode)" { $State.Phase -eq 'failed' }
    Test-That 'a reason' ([bool]$State.Reason)
    if ($mode -eq 'wrong') { Save-Picture '12 the wrong disc' }
}
Set-Mode 'again'
$State.Disc = ''
$State.Update = ''
Find-Ubuntu
Wait-For 'the second time' { $State.Phase -eq 'files' }
Test-That 'it needs no files any more' $Ui.MainButton.IsEnabled
Save-Picture '13 the second time'
Set-Mode 'missing'
Push-Button $Ui.MainButton
Wait-For 'the end without a driver' { $State.Phase -eq 'done' }
Test-That 'it says what is missing' ($Ui.ClockNote.Text -like '*driver*')
Test-That 'nothing about a disc image that is there' ($Ui.ClockNote.Text -notlike '*is not in it*')

# The game is known, but the folder has no disc image: it asks, also when no file was picked yet.
[IO.Directory]::Delete($Result, $true)
Set-Mode 'again'
$State.Disc = ''
Find-Ubuntu
Wait-For 'the third time' { $State.Phase -eq 'files' }
Push-Button $Ui.MainButton
Test-That 'it asks about the disc image' ($State.Phase -eq 'asking')
Push-Button $Ui.CopyChoice
Test-That 'no file picked, still asking' ($State.Phase -eq 'asking')
Push-Button $Ui.NoneChoice
Wait-For 'the end without a disc image' { $State.Phase -eq 'done' }
Test-That 'it says so' ($Ui.ClockNote.Text -like '*is not in it*' -and $Ui.DiscCorner.IsHitTestVisible)
Save-Picture '14 done, no disc image'
$picked = New-Disc 'later.iso'
Push-Button $Ui.DiscCorner
Test-That 'it asks how' ($State.Phase -eq 'asking')
Push-Button $Ui.CopyChoice
Wait-For 'the disc image' { $State.Phase -eq 'done' }
Test-That 'it is in the folder' ([IO.File]::Exists((Join-Path $Result 'later.iso')) -and [IO.File]::Exists($picked))
Test-That 'all is well' ($Ui.ClockNote.Text -notlike '*is not in it*' -and -not $Ui.DiscCorner.IsHitTestVisible)
'ok      failures, a second time without files, and the disc image added at the end'
$Window.Close()
[IO.Directory]::Delete($area, $true)
exit 0
