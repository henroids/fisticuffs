# The window of Fisticuffs Setup: asks for the player's files, has Ubuntu (WSL) make the game
# pack, and fills one folder to copy to the device. Windows PowerShell 5.1, nothing to install.
# scripts/build_installer.py puts this file, window.xaml, make-game-pack.sh and the fonts into
# Fisticuffs-Setup.cmd, and sets $Xaml, $LinuxScript, $Fonts and $GloveRows before this.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.IO.Compression, System.IO.Compression.FileSystem
if (-not ('Fisticuffs.Native' -as [type])) {
    Add-Type -Namespace Fisticuffs -Name Native -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint flags);
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern bool CreateHardLink(string newName, string existing, IntPtr security);
[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);
'@
}

$Guide = 'https://github.com/henroids/fisticuffs/blob/main/docs/INSTALL.md'
$UpdateName = 'TU_12K228L_000000C000000.00000000000G3'
$RoundNames = 'Get the tools', 'Read your files', 'Translate the game', "Get Android's tools", 'Build the game pack', 'Fill the folder'
$GigabytesNeeded = 20

$Wsl = Join-Path $env:SystemRoot 'System32\wsl.exe'
$WorkFolder = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Fisticuffs Setup'
$Downloads = (New-Object -ComObject Shell.Application).Namespace('shell:Downloads').Self.Path
$Result = Join-Path $Downloads 'Fisticuffs for your device'

# Phase: looking, noWindowsPart, noUbuntu, installing, restart, broken, files, asking, working, stopping, stopped, failed, done
$State = @{
    Phase = 'looking'; Distro = ''; User = ''; Disc = ''; Update = ''; HasGame = $false; DiscRight = $false; UpdateRight = $false
    Round = 0; Percent = 0; Reason = ''; Missing = @(); DiscPlace = 'copy'; Finished = $false; ShowLog = $false; Mover = $null
}
$Jobs = New-Object System.Collections.ArrayList
$LogLines = New-Object System.Collections.ArrayList
$LogFile = Join-Path $WorkFolder 'setup-log.txt'

# --- Files of our own

[void][IO.Directory]::CreateDirectory($WorkFolder)
[IO.File]::WriteAllText((Join-Path $WorkFolder 'make-game-pack.sh'), $LinuxScript.Replace("`r", ''))
foreach ($name in $Fonts.Keys) {
    $file = Join-Path $WorkFolder $name
    $bytes = [Convert]::FromBase64String($Fonts[$name])
    if (-not [IO.File]::Exists($file) -or (New-Object IO.FileInfo $file).Length -ne $bytes.Length) { [IO.File]::WriteAllBytes($file, $bytes) }
}

function Save-Choices {
    [IO.File]::WriteAllLines((Join-Path $WorkFolder 'files.txt'), [string[]]@($State.Disc, $State.Update))
}

function Write-Log([string]$text) {
    # "[12/340] ..." counts up; a new count takes the place of the last one.
    $counting = '^\[\d+/\d+\]'
    if ($LogLines.Count -and $text -match $counting -and $LogLines[$LogLines.Count - 1] -match $counting) { $LogLines.RemoveAt($LogLines.Count - 1) }
    [void]$LogLines.Add($text)
    if ($LogLines.Count -gt 400) { $LogLines.RemoveRange(0, 100) }
    try { [IO.File]::AppendAllText($LogFile, $text + "`r`n") } catch { return }
}

# --- The window

$Window = [Windows.Markup.XamlReader]::Parse($Xaml)
$fontFolder = New-Object Uri ($WorkFolder + '\')
foreach ($pair in @(@('Pixel', 'Setup Pixel'), @('Led', 'Setup Led'), @('Body', 'Setup Text'))) {
    $font = New-Object Windows.Media.FontFamily ($fontFolder, "./#$($pair[1]), Segoe UI")
    $Window.Resources[$pair[0]] = $font.PSObject.BaseObject
}
$Ui = @{}
foreach ($match in [regex]::Matches($Xaml, 'x:Name="(\w+)"')) {
    $found = $Window.FindName($match.Groups[1].Value)
    if ($found) { $Ui[$match.Groups[1].Value] = $found }
}
# On a small screen everything gets smaller together.
$room = [Windows.SystemParameters]::WorkArea
$scale = [Math]::Min(1, [Math]::Min(($room.Height - 10) / 660, ($room.Width - 10) / 960))
$Window.Width = 960 * $scale
$Window.Height = 660 * $scale

function Get-Brush([string]$name) { $Window.FindResource($name) }

# The pixel font in capitals with some air between the letters, as in the app.
function Set-Label($element, [string]$text) {
    $spaced = $text.ToUpperInvariant().ToCharArray() -join [string][char]0x200A
    if ($element -is [Windows.Controls.TextBlock]) { $element.Text = $spaced } else { $element.Content = $spaced }
    [Windows.Automation.AutomationProperties]::SetName($element, $text)
}

# A glove's bulbs, from the wrist up, as the middle of each.
function Get-Bulbs([bool]$mirrored) {
    for ($y = $GloveRows.Count - 1; $y -ge 0; $y--) {
        $row = $GloveRows[$y]
        for ($x = 0; $x -lt $row.Length; $x++) {
            $at = if ($mirrored) { $row.Length - 1 - $x } else { $x }
            if ($row[$at] -eq '#') { New-Object Windows.Point (($x * 6 + 3), ($y * 6 + 3)) }
        }
    }
}

# The first of these bulbs as one shape.
function New-Glove($bulbs, [int]$count) {
    $dots = New-Object Windows.Media.GeometryGroup
    for ($i = 0; $i -lt $count; $i++) { $dots.Children.Add((New-Object Windows.Media.EllipseGeometry ($bulbs[$i], 2.6, 2.6))) }
    $dots.Freeze()
    $dots.PSObject.BaseObject
}

$Gloves = @{ Disc = @{ Bulbs = @(Get-Bulbs $false); Lit = 0 }; Update = @{ Bulbs = @(Get-Bulbs $true); Lit = 0 } }
foreach ($which in $Gloves.Keys) { $Ui["${which}Glove"].Data = New-Glove $Gloves[$which].Bulbs $Gloves[$which].Bulbs.Count }

# The logo in the taskbar, under a name of its own there. Otherwise it is PowerShell's.
$visual = New-Object Windows.Media.DrawingVisual
$drawing = $visual.RenderOpen()
$dark = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(0x15, 0x1A, 0x1D))
$amber = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(0xCA, 0x92, 0x36))
$drawing.DrawRectangle($dark, $null, (New-Object Windows.Rect (0, 0, 192, 192)))
$drawing.PushTransform((New-Object Windows.Media.TranslateTransform (42, 24)))
$drawing.DrawGeometry($amber, $null, $Ui.UpdateGlove.Data)
$drawing.Close()
$logo = New-Object Windows.Media.Imaging.RenderTargetBitmap (192, 192, 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
$logo.Render($visual)
$Window.Icon = $logo.PSObject.BaseObject
[void][Fisticuffs.Native]::SetCurrentProcessExplicitAppUserModelID('henroids.FisticuffsSetup')

# How much of a glove is lit, 0 to 1.
function Set-Glove([string]$which, [double]$share) {
    $glove = $Gloves[$which]
    $count = [int][Math]::Floor($glove.Bulbs.Count * $share)
    if ($count -ne $glove.Lit) {
        $glove.Lit = $count
        $Ui["${which}Lit"].Data = New-Glove $glove.Bulbs $count
    }
}

# How much of the whole work is done, 0 to 1. Rounds 3 and 5 are the long ones.
function Get-Progress {
    $parts = 8, 2, 35, 5, 45, 5
    $sum = 0
    for ($i = 1; $i -lt $State.Round; $i++) { $sum += $parts[$i - 1] }
    if ($State.Round) { $sum += $parts[$State.Round - 1] * $State.Percent / 100 }
    $sum / 100
}

Set-Label $Ui.StripTitle 'Fisticuffs Setup'
Set-Label $Ui.DiscLabel 'Game disc'
Set-Label $Ui.UpdateLabel 'Title update 2'
Set-Label $Ui.FolderButton 'Open the folder'

$Cells = @(foreach ($number in 1..6) {
    $label = New-Object Windows.Controls.TextBlock -Property @{ FontSize = 9; HorizontalAlignment = 'Center' }
    $label.SetResourceReference([Windows.Controls.TextBlock]::FontFamilyProperty, 'Pixel')
    Set-Label $label "Round $number"
    $value = New-Object Windows.Controls.TextBlock -Property @{ FontSize = 30; HorizontalAlignment = 'Center' }
    $value.SetResourceReference([Windows.Controls.TextBlock]::FontFamilyProperty, 'Led')
    $name = New-Object Windows.Controls.TextBlock -Property @{ FontSize = 12.5; HorizontalAlignment = 'Center'; Text = $RoundNames[$number - 1] }
    $stack = New-Object Windows.Controls.StackPanel -Property @{ VerticalAlignment = 'Center' }
    foreach ($part in $label, $value, $name) { [void]$stack.Children.Add($part) }
    $frame = New-Object Windows.Controls.Border -Property @{ BorderThickness = 2; Margin = '4,0'; Child = $stack; Background = (Get-Brush 'Panel') }
    [void]$Ui.Rounds.Children.Add($frame)
    @{ Frame = $frame; Label = $label; Value = $value; Name = $name }
})

function Show-Clock([string]$label, [string]$big, [double]$size, [string]$line, [string]$note) {
    Set-Label $Ui.ClockLabel $label
    $Ui.ClockBig.Text = $big
    $Ui.ClockBig.FontSize = $size
    $Ui.ClockBig.LineHeight = $size * 0.86
    $Ui.ClockLine.Text = $line
    $Ui.ClockLine.Visibility = if ($line) { 'Visible' } else { 'Collapsed' }
    $Ui.ClockNote.Text = $note
}

function Show-Corner([string]$which, [string]$value, [string]$note, [bool]$lit, [string]$color) {
    $Ui["${which}Value"].Text = $value
    $Ui["${which}Value"].Foreground = Get-Brush $(if ($lit) { $color } else { 'Gold' })
    $Ui["${which}Note"].Text = $note
    # The gloves light up with their files. From the first bell on they fill with the work.
    Set-Glove $which $(if ($State.Round -and $State.Phase -ne 'done') { Get-Progress } elseif ($lit) { 1 } else { 0 })
}

# Is there a disc image in the folder for the device?
function Test-DiscInFolder { [IO.Directory]::Exists($Result) -and [IO.Directory]::GetFiles($Result, '*.iso').Count -gt 0 }

function Test-Ready { $State.HasGame -or ($State.Disc -and $State.Update) }

function Update-Window {
    $phase = $State.Phase
    $busy = $phase -in 'working', 'stopping'

    if ($State.Disc) { Show-Corner 'Disc' ([IO.Path]::GetFileName($State.Disc)) $(if ($State.DiscRight) { 'The right version' } else { 'Xbox 360 disc image' }) $true 'Mint' }
    elseif ($State.HasGame) { Show-Corner 'Disc' 'Known' $(if ($phase -eq 'done' -and -not (Test-DiscInFolder)) { 'Not in the folder. Click here to add it' } else { 'Read the last time' }) $true 'Mint' }
    else { Show-Corner 'Disc' "Choose$([char]0x2026)" 'Your .iso file' $false 'Mint' }
    if ($State.Update) { Show-Corner 'Update' $(if ($State.UpdateRight) { 'Right' } else { 'Found' }) ([IO.Path]::GetFileName($State.Update)) $true 'Lavender' }
    elseif ($State.HasGame) { Show-Corner 'Update' 'Known' 'Read the last time' $true 'Lavender' }
    else { Show-Corner 'Update' "Choose$([char]0x2026)" 'The file or its .zip' $false 'Lavender' }
    $free = $phase -in 'looking', 'noWindowsPart', 'noUbuntu', 'files', 'stopped', 'failed', 'broken'
    $Ui.UpdateCorner.IsHitTestVisible = $Ui.UpdateCorner.Focusable = $free
    $Ui.DiscCorner.IsHitTestVisible = $Ui.DiscCorner.Focusable = $free -or ($phase -eq 'done' -and -not (Test-DiscInFolder))

    for ($i = 1; $i -le 6; $i++) {
        $cell = $Cells[$i - 1]
        $now = $i -eq $State.Round -and $phase -ne 'done'
        $past = $i -lt $State.Round -or $phase -eq 'done'
        $cell.Value.Text = if ($past) { 'done' } elseif ($now) { "$($State.Percent)%" } else { [string][char]0x2013 }
        $cell.Value.Foreground = Get-Brush $(if ($past) { 'Mint' } elseif ($now) { 'Gold' } else { 'Muted' })
        $cell.Label.Foreground = Get-Brush $(if ($now) { 'Gold' } else { 'Muted' })
        $cell.Name.Foreground = Get-Brush $(if ($past -or $now) { 'Text' } else { 'Muted' })
        $cell.Frame.BorderBrush = Get-Brush $(if ($now) { 'Gold' } else { 'Line' })
    }

    $main = ''
    switch ($phase) {
        'looking' { Show-Clock 'Before the bell' 'One moment' 80 '' 'Looking for Ubuntu in Windows.' }
        'noWindowsPart' {
            Show-Clock 'Before the bell' 'Ubuntu first' 80 '' "The game pack is made in Ubuntu, which runs inside Windows. First Windows has to be prepared for it.`nWindows asks for permission. Afterwards restart the PC and open this file again."
            $main = 'Prepare Windows'
        }
        'noUbuntu' {
            Show-Clock 'Before the bell' 'Ubuntu first' 80 '' "The game pack is made in Ubuntu, which runs inside Windows. A black window opens and asks for a new user name (small letters) and a password. Nothing shows while you type the password.`nWhen a line ends in `$, close the black window."
            $main = 'Install Ubuntu'
        }
        'installing' { Show-Clock 'Before the bell' 'Installing' 80 '' "Go on in the other window. It can take some minutes. Close it when it is finished, and this one goes on." }
        'restart' { Show-Clock 'Before the bell' 'Restart the PC' 68 '' 'Then open this file again. Your choices are remembered.' }
        'broken' { Show-Clock 'Before the bell' "Ubuntu doesn't start" 58 '' $State.Reason; $main = 'Look again' }
        'files' {
            if ($State.HasGame) { Show-Clock 'Before the bell' 'Ready' 110 '' 'Much is there from the last time. Only what has changed is made again.' }
            elseif (Test-Ready) { Show-Clock 'Before the bell' 'Ready' 110 '' "The first time takes one to a few hours. You can stop and go on later.`nIt downloads the tools it needs and accepts the Android SDK licences for you." }
            else { Show-Clock 'Before the bell' 'Pick your files' 80 '' "Click the two corners: your own disc image of Fight Night Champion (USA, Europe) and title update 2. Nothing is uploaded." }
            $main = 'Make the game pack'
        }
        'asking' {
            $more = if ($State.Disc) { "$([Math]::Round((New-Object IO.FileInfo $State.Disc).Length / 1GB, 1)) GB" } else { 'You pick the file next' }
            Show-Clock 'One question' 'The disc image' 64 '' "The device needs it once, too. Should it be in the folder that you copy there? ($more.)"
        }
        'working' {
            $notes = @{
                1 = 'What the PC needs to build.'
                2 = 'Is it the right version of the game, and the right update?'
                3 = "One of the two long rounds. You can use the PC. It stays awake by itself."
                4 = 'From Google. About 2 GB with what is unpacked.'
                5 = "The longest round. You can use the PC. It stays awake by itself."
                6 = 'The app, the game pack, the drivers and your disc image.'
            }
            Show-Clock "Round $([Math]::Max(1, $State.Round)) of 6" "$($State.Percent)%" 150 $RoundNames[[Math]::Max(1, $State.Round) - 1] $notes[[Math]::Max(1, $State.Round)]
            $main = 'Stop for now'
        }
        'stopping' { Show-Clock 'Break' 'Stopping' 80 '' 'One moment.' }
        'stopped' { Show-Clock 'Break' 'Stopped' 100 '' 'What is finished stays. Go on whenever you like, also after a restart.'; $main = 'Go on' }
        'failed' { Show-Clock 'Knocked down' "That didn't work" 62 '' $State.Reason; $main = 'Try again' }
        'done' {
            $note = "Copy the folder ""$([IO.Path]::GetFileName($Result))"" to your device. ""Read me first"" in it says what to do there."
            if ($State.Missing -contains 'app') { $note += "`nThe app couldn't be downloaded. Get it on the device from github.com/henroids/fisticuffs/releases." }
            if ($State.Missing -contains 'driver') { $note += "`nA driver couldn't be downloaded. The install guide says where it is." }
            if ($State.Reason) { $note += "`n$($State.Reason)" }
            elseif (-not (Test-DiscInFolder)) { $note += "`nYour disc image is not in it. The device needs it the first time. Click Game disc to add it, or copy it yourself." }
            Show-Clock 'The winner' 'Ready to copy' 74 '' $note
            $main = 'Open the folder'
        }
    }
    $Ui.Choices.Visibility = if ($phase -eq 'asking') { 'Visible' } else { 'Collapsed' }
    if ($phase -eq 'asking') { [void]$Ui.CopyChoice.Focus() }
    if ($main) { Set-Label $Ui.MainButton $main } else { Set-Label $Ui.MainButton $(if ($phase -eq 'asking') { 'Choose one' } else { 'Please wait' }) }
    $Ui.MainButton.IsEnabled = [bool]$main -and ($phase -ne 'files' -or (Test-Ready))
    if ($phase -eq 'done') { Set-Label $Ui.FolderButton 'Install guide' } else { Set-Label $Ui.FolderButton 'Open the folder' }
    $Ui.FolderButton.IsEnabled = $phase -eq 'done' -or (-not $busy -and [IO.File]::Exists((Join-Path $Result 'Fisticuffs-game.zip')))
    Set-Label $Ui.LogButton $(if ($State.ShowLog) { 'Hide log' } else { 'Show log' })
    $Ui.LogView.Visibility = if ($State.ShowLog) { 'Visible' } else { 'Collapsed' }
    $Ui.ClockView.Visibility = if ($State.ShowLog) { 'Collapsed' } else { 'Visible' }
    Update-LogView
}

function Update-LogView {
    if (-not $State.ShowLog) { return }
    $text = $LogLines -join "`r`n"
    if ($Ui.LogView.Text -ne $text) {
        $Ui.LogView.Text = $text
        $Ui.LogView.ScrollToEnd()
    }
}

function Set-Phase([string]$phase) {
    $State.Phase = $phase
    if ($phase -eq 'files') { $State.Round = 0 }
    # Awake while it works: "continuous" with and without "system required".
    [void][Fisticuffs.Native]::SetThreadExecutionState($(if ($phase -eq 'working') { [uint32]2147483649 } else { [uint32]2147483648 }))
    Update-Window
}

# Asks yes or no in a small window of Windows' own.
function Read-YesNo([string]$text) {
    [Windows.MessageBox]::Show($Window, $text, 'Fisticuffs Setup', 'YesNo', 'Question') -eq 'Yes'
}

function Show-Note([string]$text) {
    [void][Windows.MessageBox]::Show($Window, $text, 'Fisticuffs Setup', 'OK', 'Information')
}

# --- Programs that run beside the window

function New-Start([string]$arguments) {
    $start = New-Object Diagnostics.ProcessStartInfo ($Wsl, $arguments)
    $start.WorkingDirectory = $WorkFolder
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start
}

# Runs wsl.exe. onLine gets each line, onEnd the exit code.
function Start-Wsl([string]$arguments, [scriptblock]$onLine, [scriptblock]$onEnd) {
    $start = New-Start $arguments
    $start.RedirectStandardInput = $start.RedirectStandardOutput = $start.RedirectStandardError = $true
    $start.StandardOutputEncoding = $start.StandardErrorEncoding = New-Object Text.UTF8Encoding $false
    try { $process = [Diagnostics.Process]::Start($start) } catch {
        Write-Log $_.Exception.Message
        & $onEnd -1
        return
    }
    $process.StandardInput.Close()
    [void]$Jobs.Add(@{
        Process = $process; OnLine = $onLine; OnEnd = $onEnd
        Streams = @($process.StandardOutput, $process.StandardError)
        Reads = @($process.StandardOutput.ReadLineAsync(), $process.StandardError.ReadLineAsync())
    })
}

function Step-Jobs {
    foreach ($job in @($Jobs)) {
        for ($i = 0; $i -lt $job.Reads.Count; $i++) {
            for ($count = 0; $count -lt 300 -and $job.Reads[$i] -and $job.Reads[$i].IsCompleted; $count++) {
                $line = if ($job.Reads[$i].IsFaulted) { $null } else { $job.Reads[$i].Result }
                if ($null -eq $line) { $job.Reads[$i] = $null; break }
                $job.Reads[$i] = $job.Streams[$i].ReadLineAsync()
                # Windows' own messages come as UTF-16: every second byte is zero.
                $line = $line.Replace([string][char]0, '').Trim([char]0xFEFF, [char]0xFFFD, "`r").TrimEnd()
                if ($line) { & $job.OnLine $line }
            }
        }
        if (-not $job.Reads[0] -and -not $job.Reads[1] -and $job.Process.HasExited) {
            $Jobs.Remove($job)
            & $job.OnEnd $job.Process.ExitCode
        }
    }
}

# --- Is Ubuntu there?

function Find-Ubuntu {
    Set-Phase 'looking'
    $State.Found = @()
    $State.Reason = ''
    Start-Wsl '-l -q' { param($line) if ($line -match '^Ubuntu[\w.-]*$') { $State.Found += $line } } {
        param($code)
        if ($code -eq 0 -and $State.Found.Count) {
            $State.Found = @($State.Found | Sort-Object { $_ -ne 'Ubuntu-24.04' })
            Test-NextUbuntu
        } else {
            Start-Wsl '--status' { param($line) Write-Log $line } {
                param($code)
                if ($code -eq 0) { Set-Phase 'noUbuntu' } else { Set-Phase 'noWindowsPart' }
            }
        }
    }
}

function Test-NextUbuntu {
    if (-not $State.Found.Count) {
        if ($State.Reason) { Set-Phase 'broken' } else { Set-Phase 'noUbuntu' }
        return
    }
    $State.Distro = $State.Found[0]
    $State.Found = @($State.Found | Select-Object -Skip 1)
    $State.Probe = @{}
    Start-Wsl "-d $($State.Distro) -e bash ./make-game-pack.sh probe" {
        param($line)
        if ($line -match '^##(\w+) ?(.*)$') { $State.Probe[$Matches[1]] = $Matches[2] } else { Write-Log $line; $State.Probe['LAST'] = $line }
    } {
        param($code)
        if ($State.Probe['VERSION'] -eq '24.04') {
            $State.Reason = ''
            $State.User = $State.Probe['USER']
            $State.HasGame = $State.Probe.ContainsKey('GAME')
            Set-Phase 'files'
        } else {
            if (-not $State.Probe['VERSION']) { $State.Reason = Get-WslReason "$($State.Probe['LAST'])" }
            Test-NextUbuntu
        }
    }
}

function Get-WslReason([string]$message) {
    $all = "$message $(($LogLines | Select-Object -Last 8) -join ' ')"
    if ($all -match '0x80370102|0x80370114|0x80370109') {
        return "Virtualization is off. Switch it on in the PC's BIOS (often named Intel VT-x, AMD-V or SVM), or restart the PC if you have just prepared Windows."
    }
    if ($message) { return "Windows says: $message`nRestarting the PC often helps." }
    'Restarting the PC often helps. The log says more.'
}

# Opens a console window for Windows' own installer and waits for its end.
function Start-Install([string]$arguments, [bool]$asAdministrator, [scriptblock]$onEnd) {
    $start = New-Object Diagnostics.ProcessStartInfo ($Wsl, $arguments)
    $start.UseShellExecute = $true
    if ($asAdministrator) { $start.Verb = 'runas' }
    try { $process = [Diagnostics.Process]::Start($start) } catch {
        $State.Reason = 'Windows did not give permission, or it is too old for Ubuntu (it needs Windows 10 version 2004 or newer, or Windows 11).'
        Set-Phase 'broken'
        return
    }
    Set-Phase 'installing'
    [void]$Jobs.Add(@{ Process = $process; Reads = @($null, $null); OnLine = {}; OnEnd = $onEnd })
}

function Install-Ubuntu {
    Save-Choices
    if ($State.Phase -eq 'noWindowsPart') {
        Start-Install '--install --no-distribution' $true {
            param($code)
            if ($code -eq 0) { Set-Phase 'restart' } else {
                $State.Reason = "Windows couldn't be prepared (it says $code). Is the PC online and Windows up to date? The install guide has the way by hand."
                Set-Phase 'broken'
            }
        }
    } else {
        Start-Install '--install -d Ubuntu-24.04' $false { Find-Ubuntu }
    }
}

# --- The player's files

# What is wrong with a disc image, or nothing.
function Test-Disc([string]$path) {
    try {
        $file = New-Object IO.FileStream ($path, 'Open', 'Read', 'ReadWrite')
        try {
            $magic = New-Object byte[] 20
            foreach ($start in 0L, 0xFD90000L, 0x2080000L, 0x18300000L) {
                if ($start + 0x10014 -gt $file.Length) { continue }
                [void]$file.Seek($start + 0x10000, 'Begin')
                [void]$file.Read($magic, 0, 20)
                if ([Text.Encoding]::ASCII.GetString($magic) -ceq 'MICROSOFT*XBOX*MEDIA') { return '' }
            }
        } finally { $file.Dispose() }
        "This isn't the disc image of an Xbox 360 game."
    } catch { "The file can't be opened: $($_.Exception.Message)" }
}

function Test-Update([string]$path) {
    try {
        if ([IO.Path]::GetExtension($path) -eq '.zip') {
            $zip = [IO.Compression.ZipFile]::OpenRead($path)
            try { if (@($zip.Entries | Where-Object { $_.Name -in $UpdateName, 'default.xexp' }).Count) { return '' } } finally { $zip.Dispose() }
        } else {
            $file = New-Object IO.FileStream ($path, 'Open', 'Read', 'ReadWrite')
            try {
                $magic = New-Object byte[] 4
                [void]$file.Read($magic, 0, 4)
                if ([Text.Encoding]::ASCII.GetString($magic) -cin 'LIVE', 'PIRS', 'CON ', 'XEX2') { return '' }
            } finally { $file.Dispose() }
        }
        "This isn't title update 2. It is a file named $UpdateName, or a .zip with it."
    } catch { "The file can't be opened: $($_.Exception.Message)" }
}

function Set-Disc([string]$path) {
    $problem = Test-Disc $path
    if ($problem) { Show-Note $problem; return }
    $State.Disc = $path
    $State.DiscRight = $false
    Save-Choices
    Update-Window
}

function Set-Update([string]$path) {
    $problem = Test-Update $path
    if ($problem) { Show-Note $problem; return }
    $State.Update = $path
    $State.UpdateRight = $false
    Save-Choices
    Update-Window
}

function Find-Update {
    foreach ($file in (New-Object IO.DirectoryInfo $Downloads).GetFiles()) {
        $likely = $file.Name -in $UpdateName, 'default.xexp' -or ($file.Extension -eq '.zip' -and $file.Length -lt 64MB)
        if ($likely -and -not (Test-Update $file.FullName)) { return $file.FullName }
    }
    ''
}

function Read-File([string]$title, [string]$filter) {
    $dialog = New-Object Microsoft.Win32.OpenFileDialog -Property @{ Title = $title; Filter = $filter; InitialDirectory = $Downloads }
    if ($dialog.ShowDialog($Window)) { $dialog.FileName } else { '' }
}

function Read-Disc {
    $path = Read-File 'Your disc image of Fight Night Champion' 'Disc images (*.iso)|*.iso|All files|*.*'
    if ($path) { Set-Disc $path }
}

# --- At work

# The answer to the question about the disc image. After the work, it is only put into the folder.
function Set-Place([string]$place) {
    if ($place -ne 'none' -and -not $State.Disc) {
        Read-Disc
        if (-not $State.Disc) { return }
    }
    $State.DiscPlace = $place
    if (-not $State.Finished) { Start-Work; return }
    $State.Reason = ''
    if ($place -eq 'none') { Set-Phase 'done'; return }
    $State.Round = 6
    $State.Percent = 35
    Set-Phase 'working'
    Start-Mover
}

function Start-Work {
    foreach ($path in $State.Disc, $State.Update) {
        if ($path -and -not [IO.File]::Exists($path)) {
            Show-Note "This file isn't there any more: $path"
            if ($path -eq $State.Disc) { $State.Disc = '' } else { $State.Update = '' }
            Set-Phase 'files'
            return
        }
    }
    $drive = New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($WorkFolder))
    $free = [Math]::Floor($drive.AvailableFreeSpace / 1GB)
    if (-not $State.HasGame -and $free -lt $GigabytesNeeded) {
        if (-not (Read-YesNo "Drive $($drive.Name) has $free GB free. The first time needs about $GigabytesNeeded GB. Start all the same?")) { Set-Phase 'files'; return }
    }
    [void][IO.Directory]::CreateDirectory($Result)
    $State.Round = 1
    $State.Percent = 0
    $State.Reason = ''
    $State.Missing = @()
    $State.Finished = $false
    $LogLines.Clear()
    [IO.File]::WriteAllText($LogFile, '')
    [IO.File]::WriteAllLines((Join-Path $WorkFolder 'job.txt'), [string[]]@($State.User, $State.Disc, $State.Update, $Result))
    Set-Phase 'working'
    Start-Wsl "-d $($State.Distro) -u root -e bash ./make-game-pack.sh make" { param($line) Read-WorkLine $line } { param($code) Complete-Work }
}

function Read-WorkLine([string]$line) {
    if ($line -notmatch '^##(\w+) ?(.*)$') { Write-Log $line; return }
    $value = $Matches[2]
    switch ($Matches[1]) {
        'STEP' { $State.Round = [int]$value; $State.Percent = 0 }
        'PERCENT' { $State.Percent = [Math]::Max($State.Percent, [Math]::Min(100, [int]$value)) }
        'DISC' { $State.DiscRight = $true }
        'UPDATE' { $State.UpdateRight = $true }
        'MISSING' { $State.Missing += $value }
        'STOP' { $State.Reason = $value; Write-Log $value }
        'DONE' { $State.Finished = $true }
    }
    Update-Window
}

function Complete-Work {
    if ($State.Phase -eq 'stopping') { Set-Phase 'stopped'; return }
    if ($State.Finished) {
        $State.HasGame = $true
        if ($State.Disc -and $State.DiscPlace -ne 'none') { Start-Mover } else { Set-Phase 'done' }
        return
    }
    if (-not $State.Reason) { $State.Reason = Get-WslReason '' }
    try { [IO.File]::Copy($LogFile, (Join-Path $Downloads 'fisticuffs-build-log.txt'), $true) } catch { Write-Log $_.Exception.Message }
    Set-Phase 'failed'
}

# Puts the disc image into the folder, beside the window, as that can take minutes. Runs in a
# PowerShell of its own, so it can't use anything from here.
$MoverScript = {
    param($from, $to, $how)
    # Without this it would go on after an error, up to deleting a file that was never copied.
    $ErrorActionPreference = 'Stop'
    if ($from -eq $to) { return }
    $length = (New-Object IO.FileInfo $from).Length
    # From the last time.
    if ([IO.File]::Exists($to) -and (New-Object IO.FileInfo $to).Length -eq $length) { return }
    if ([IO.File]::Exists($to)) { [IO.File]::Delete($to) }
    $sameDrive = [IO.Path]::GetPathRoot($from) -eq [IO.Path]::GetPathRoot($to)
    if ($sameDrive -and $how -eq 'move') { [IO.File]::Move($from, $to); return }
    # A second name for the same file: at once, and without taking more space.
    if ($sameDrive -and [Fisticuffs.Native]::CreateHardLink($to, $from, [IntPtr]::Zero)) { return }
    [IO.File]::Copy($from, "$to.part", $true)
    if ((New-Object IO.FileInfo "$to.part").Length -ne $length) { throw 'The copy is not complete.' }
    [IO.File]::Move("$to.part", $to)
    if ($how -eq 'move') { [IO.File]::Delete($from) }
}

function Start-Mover {
    $target = Join-Path $Result ([IO.Path]::GetFileName($State.Disc))
    $shell = [PowerShell]::Create()
    [void]$shell.AddScript($MoverScript.ToString()).AddArgument($State.Disc).AddArgument($target).AddArgument($State.DiscPlace)
    $State.Mover = @{ Shell = $shell; Target = $target; Length = (New-Object IO.FileInfo $State.Disc).Length; Run = $shell.BeginInvoke() }
}

function Step-Mover {
    $mover = $State.Mover
    if (-not $mover) { return }
    if (-not $mover.Run.IsCompleted) {
        $part = New-Object IO.FileInfo "$($mover.Target).part"
        if ($part.Exists) { $State.Percent = 35 + [int][Math]::Floor(64 * $part.Length / $mover.Length); Update-Window }
        return
    }
    $State.Mover = $null
    try {
        [void]$mover.Shell.EndInvoke($mover.Run)
        if ($State.DiscPlace -eq 'move') { $State.Disc = $mover.Target; Save-Choices }
    } catch {
        $problem = $_.Exception
        while ($problem.InnerException) { $problem = $problem.InnerException }
        $State.Reason = "The disc image isn't in it: $($problem.Message) It is still where it was."
        Write-Log $State.Reason
        try { [IO.File]::Delete("$($mover.Target).part") } catch { Write-Log $_.Exception.Message }
    }
    $mover.Shell.Dispose()
    Set-Phase 'done'
}

function Stop-Work {
    Set-Phase 'stopping'
    Start-Wsl "-d $($State.Distro) -u root -e bash ./make-game-pack.sh stop" { param($line) Write-Log $line } {
        param($code)
        # The run ends by itself then. If it doesn't, its window side is ended.
        foreach ($job in @($Jobs)) { if (-not $job.Process.WaitForExit(3000)) { $job.Process.Kill() } }
    }
}

# --- What the buttons do

$Ui.MainButton.Add_Click({
    switch ($State.Phase) {
        'noWindowsPart' { Install-Ubuntu }
        'noUbuntu' { Install-Ubuntu }
        'broken' { Find-Ubuntu }
        'working' { if ($State.Mover -or $State.Finished) { Show-Note 'The disc image is being copied. That is the last part, and it has to finish.' } else { Stop-Work } }
        'done' { Start-Process explorer.exe "`"$Result`"" }
        { $_ -in 'files', 'stopped', 'failed' } {
            $State.Round = 0
            $State.Finished = $false
            if (-not (Test-Ready)) { Set-Phase 'files' }
            elseif ($State.Disc -or -not (Test-DiscInFolder)) { Set-Phase 'asking' }
            else { Start-Work }
        }
    }
})
Set-Label $Ui.CopyChoice 'Copy it. The file also stays where it is'
Set-Label $Ui.MoveChoice 'Move it into the folder'
Set-Label $Ui.NoneChoice "Leave it out. I'll copy it myself"
$Ui.CopyChoice.Add_Click({ Set-Place 'copy' })
$Ui.MoveChoice.Add_Click({ Set-Place 'move' })
$Ui.NoneChoice.Add_Click({ Set-Place 'none' })
$Ui.DiscCorner.Add_Click({
    Read-Disc
    if ($State.Phase -eq 'done' -and $State.Disc) { Set-Phase 'asking' }
})
$Ui.UpdateCorner.Add_Click({
    $path = Read-File 'Your title update 2' "Title update 2|TU_*;*.zip;*.xexp|All files|*.*"
    if ($path) { Set-Update $path }
})
$Ui.FolderButton.Add_Click({ if ($State.Phase -eq 'done') { Start-Process $Guide } else { Start-Process explorer.exe "`"$Result`"" } })
$Ui.LogButton.Add_Click({ $State.ShowLog = -not $State.ShowLog; Update-Window })
$Ui.MinimizeButton.Add_Click({ $Window.WindowState = 'Minimized' })
$Ui.CloseButton.Add_Click({ $Window.Close() })
$Ui.Strip.Add_MouseLeftButtonDown({ $Window.DragMove() })

$Window.Add_Closing({
    param($sender, $close)
    if ($State.Mover) {
        Show-Note 'The disc image is being copied. That is the last part, and it has to finish.'
        $close.Cancel = $true
    } elseif ($State.Phase -eq 'working') {
        if (Read-YesNo 'Stop and close? What is finished stays, and the next time goes on from there.') {
            $process = [Diagnostics.Process]::Start((New-Start "-d $($State.Distro) -u root -e bash ./make-game-pack.sh stop"))
            [void]$process.WaitForExit(8000)
        } else { $close.Cancel = $true }
    }
})

$Timer = New-Object Windows.Threading.DispatcherTimer -Property @{ Interval = [TimeSpan]::FromMilliseconds(150) }
$Timer.Add_Tick({ Step-Jobs; Step-Mover; Update-LogView })

# What was chosen before a restart, or what is in Downloads.
$remembered = Join-Path $WorkFolder 'files.txt'
if ([IO.File]::Exists($remembered)) {
    $lines = @([IO.File]::ReadAllLines($remembered)) + '', ''
    if ($lines[0] -and [IO.File]::Exists($lines[0]) -and -not (Test-Disc $lines[0])) { $State.Disc = $lines[0] }
    if ($lines[1] -and [IO.File]::Exists($lines[1]) -and -not (Test-Update $lines[1])) { $State.Update = $lines[1] }
}
if (-not $State.Update) { $State.Update = Find-Update }
Update-Window

if (-not $env:FNC_SETUP_TEST) {
    $Window.Add_ContentRendered({ $Timer.Start(); Find-Ubuntu })
    [void]$Window.ShowDialog()
}
