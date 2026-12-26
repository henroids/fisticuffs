@echo off
rem Fisticuffs Setup: makes the game pack from your own disc and fills a folder for your device.
rem Double-click it. Made by scripts/build_installer.py from scripts/installer/ in
rem https://github.com/henroids/fisticuffs (Apache-2.0; the fonts inside: SIL Open Font License 1.1).
setlocal DisableDelayedExpansion
set "FNC_SETUP_FILE=%~f0"
start "" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command "try { $t = [IO.File]::ReadAllText($env:FNC_SETUP_FILE); . ([ScriptBlock]::Create($t.Substring($t.IndexOf('#' + ':window')))) } catch { [void](New-Object -ComObject WScript.Shell).Popup('Fisticuffs Setup could not start: ' + $_.Exception.Message) }"
exit /b
#:window
$Xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Fisticuffs Setup" Width="960" Height="660" WindowStyle="None" ResizeMode="CanMinimize"
        WindowStartupLocation="CenterScreen" Background="#060805" UseLayoutRounding="True">
  <Window.Resources>
    <SolidColorBrush x:Key="Line" Color="#2E3524"/>
    <SolidColorBrush x:Key="Panel" Color="#0B0F09"/>
    <SolidColorBrush x:Key="Surface" Color="#141A10"/>
    <SolidColorBrush x:Key="Text" Color="#E6EEC6"/>
    <SolidColorBrush x:Key="Muted" Color="#8A937A"/>
    <SolidColorBrush x:Key="Gold" Color="#E9A93F"/>
    <SolidColorBrush x:Key="Mint" Color="#BFF2CC"/>
    <SolidColorBrush x:Key="Lavender" Color="#D9D4F5"/>
    <SolidColorBrush x:Key="Board" Color="#060805"/>
    <SolidColorBrush x:Key="Strip" Color="#5A59A6"/>
    <SolidColorBrush x:Key="OnStrip" Color="#F4F2FF"/>
    <DrawingBrush x:Key="Bulbs" TileMode="Tile" Viewport="0,0,6,6" ViewportUnits="Absolute" Viewbox="0,0,6,6" ViewboxUnits="Absolute">
      <DrawingBrush.Drawing>
        <DrawingGroup>
          <GeometryDrawing Brush="#060805"><GeometryDrawing.Geometry><RectangleGeometry Rect="0,0,6,6"/></GeometryDrawing.Geometry></GeometryDrawing>
          <GeometryDrawing Brush="#141912"><GeometryDrawing.Geometry><EllipseGeometry Center="3,3" RadiusX="2.3" RadiusY="2.3"/></GeometryDrawing.Geometry></GeometryDrawing>
        </DrawingGroup>
      </DrawingBrush.Drawing>
    </DrawingBrush>

    <!-- A square button. -->
    <Style x:Key="Flat" TargetType="Button">
      <Setter Property="Foreground" Value="{StaticResource Text}"/>
      <Setter Property="Background" Value="{StaticResource Surface}"/>
      <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
      <Setter Property="BorderThickness" Value="2"/>
      <Setter Property="FontFamily" Value="{DynamicResource Pixel}"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Frame" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}">
              <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"
                                VerticalAlignment="{TemplateBinding VerticalContentAlignment}"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Frame" Property="BorderBrush" Value="{StaticResource Mint}"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Frame" Property="BorderBrush" Value="{StaticResource Mint}"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Frame" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource Flat}">
      <Setter Property="Background" Value="{StaticResource Mint}"/>
      <Setter Property="BorderBrush" Value="{StaticResource Mint}"/>
      <Setter Property="Foreground" Value="{StaticResource Board}"/>
      <Setter Property="FontSize" Value="19"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="White"/></Trigger>
        <Trigger Property="IsKeyboardFocused" Value="True"><Setter Property="Background" Value="White"/></Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="Corner" TargetType="Button" BasedOn="{StaticResource Flat}">
      <Setter Property="Background" Value="{StaticResource Panel}"/>
      <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
      <Setter Property="VerticalContentAlignment" Value="Stretch"/>
      <Style.Triggers>
        <Trigger Property="IsEnabled" Value="False"><Setter Property="Cursor" Value="Arrow"/></Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="StripButton" TargetType="Button" BasedOn="{StaticResource Flat}">
      <Setter Property="Background" Value="{StaticResource Strip}"/>
      <Setter Property="BorderBrush" Value="{StaticResource Strip}"/>
      <Setter Property="Foreground" Value="{StaticResource OnStrip}"/>
      <Setter Property="FontFamily" Value="Segoe UI"/>
      <Setter Property="FontSize" Value="16"/>
      <Setter Property="Width" Value="46"/>
    </Style>
  </Window.Resources>

  <Viewbox Stretch="Uniform">
    <Grid Width="960" Height="660" Background="{StaticResource Bulbs}" TextElement.Foreground="{StaticResource Text}"
          TextElement.FontFamily="{DynamicResource Body}" TextElement.FontSize="15">
      <Grid.RowDefinitions>
        <RowDefinition Height="44"/>
        <RowDefinition Height="*"/>
      </Grid.RowDefinitions>

      <DockPanel x:Name="Strip" Background="{StaticResource Strip}" LastChildFill="True">
        <Button x:Name="CloseButton" DockPanel.Dock="Right" Style="{StaticResource StripButton}" Content="&#x2715;" AutomationProperties.Name="Close"/>
        <Button x:Name="MinimizeButton" DockPanel.Dock="Right" Style="{StaticResource StripButton}" Content="&#x2013;" AutomationProperties.Name="Minimize"/>
        <TextBlock x:Name="StripTitle" Margin="16,0,0,0" VerticalAlignment="Center" FontFamily="{DynamicResource Pixel}" FontSize="19"
                   Foreground="{StaticResource OnStrip}"/>
      </DockPanel>

      <Grid Grid.Row="1" Margin="22,18">
        <Grid.RowDefinitions>
          <RowDefinition Height="*"/>
          <RowDefinition Height="14"/>
          <RowDefinition Height="92"/>
          <RowDefinition Height="14"/>
          <RowDefinition Height="56"/>
        </Grid.RowDefinitions>
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="206"/>
          <ColumnDefinition Width="14"/>
          <ColumnDefinition Width="*"/>
          <ColumnDefinition Width="14"/>
          <ColumnDefinition Width="206"/>
        </Grid.ColumnDefinitions>

        <Button x:Name="DiscCorner" Style="{StaticResource Corner}">
          <DockPanel>
            <Rectangle DockPanel.Dock="Top" Height="6" Fill="{StaticResource Mint}"/>
            <StackPanel VerticalAlignment="Center" Margin="8,0">
              <Grid Width="108" Height="144">
                <Path x:Name="DiscGlove" Fill="{StaticResource Line}"/>
                <Path x:Name="DiscLit" Fill="{StaticResource Mint}"/>
              </Grid>
              <TextBlock x:Name="DiscLabel" Margin="0,16,0,0" HorizontalAlignment="Center" FontFamily="{DynamicResource Pixel}" Foreground="{StaticResource Muted}"/>
              <TextBlock x:Name="DiscValue" Margin="0,6,0,0" HorizontalAlignment="Center" FontFamily="{DynamicResource Led}" FontSize="32" TextTrimming="CharacterEllipsis"/>
              <TextBlock x:Name="DiscNote" HorizontalAlignment="Center" TextAlignment="Center" FontFamily="{DynamicResource Body}" FontSize="13" TextWrapping="Wrap" Foreground="{StaticResource Muted}"/>
            </StackPanel>
          </DockPanel>
        </Button>

        <Border Grid.Column="2" Background="{StaticResource Panel}" BorderBrush="{StaticResource Line}" BorderThickness="2">
          <Grid>
            <StackPanel x:Name="ClockView" VerticalAlignment="Center" Margin="22,8">
              <TextBlock x:Name="ClockLabel" HorizontalAlignment="Center" FontFamily="{DynamicResource Pixel}" FontSize="17" Foreground="{StaticResource Gold}"/>
              <TextBlock x:Name="ClockBig" HorizontalAlignment="Center" TextAlignment="Center" TextWrapping="Wrap" FontFamily="{DynamicResource Led}"
                         Foreground="{StaticResource Gold}" LineStackingStrategy="BlockLineHeight"/>
              <TextBlock x:Name="ClockLine" HorizontalAlignment="Center" TextAlignment="Center" TextWrapping="Wrap" FontFamily="{DynamicResource Led}" FontSize="36"/>
              <TextBlock x:Name="ClockNote" Margin="0,8,0,0" MaxWidth="410" HorizontalAlignment="Center" TextAlignment="Center" TextWrapping="Wrap"
                         LineHeight="21" Foreground="{StaticResource Muted}"/>
              <StackPanel x:Name="Choices" Margin="0,12,0,0" Visibility="Collapsed">
                <Button x:Name="CopyChoice" Style="{StaticResource Flat}" Height="42" Margin="0,0,0,8"/>
                <Button x:Name="MoveChoice" Style="{StaticResource Flat}" Height="42" Margin="0,0,0,8"/>
                <Button x:Name="NoneChoice" Style="{StaticResource Flat}" Height="42"/>
              </StackPanel>
            </StackPanel>
            <TextBox x:Name="LogView" Visibility="Collapsed" IsReadOnly="True" BorderThickness="0" Padding="10" Background="{StaticResource Panel}"
                     Foreground="{StaticResource Text}" FontFamily="Consolas" FontSize="12" TextWrapping="NoWrap"
                     VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto"/>
          </Grid>
        </Border>

        <Button x:Name="UpdateCorner" Grid.Column="4" Style="{StaticResource Corner}">
          <DockPanel>
            <Rectangle DockPanel.Dock="Top" Height="6" Fill="{StaticResource Lavender}"/>
            <StackPanel VerticalAlignment="Center" Margin="8,0">
              <Grid Width="108" Height="144">
                <Path x:Name="UpdateGlove" Fill="{StaticResource Line}"/>
                <Path x:Name="UpdateLit" Fill="{StaticResource Lavender}"/>
              </Grid>
              <TextBlock x:Name="UpdateLabel" Margin="0,16,0,0" HorizontalAlignment="Center" FontFamily="{DynamicResource Pixel}" Foreground="{StaticResource Muted}"/>
              <TextBlock x:Name="UpdateValue" Margin="0,6,0,0" HorizontalAlignment="Center" FontFamily="{DynamicResource Led}" FontSize="32" TextTrimming="CharacterEllipsis"/>
              <TextBlock x:Name="UpdateNote" HorizontalAlignment="Center" TextAlignment="Center" FontFamily="{DynamicResource Body}" FontSize="13" TextWrapping="Wrap" Foreground="{StaticResource Muted}"/>
            </StackPanel>
          </DockPanel>
        </Button>

        <UniformGrid x:Name="Rounds" Grid.Row="2" Grid.ColumnSpan="5" Rows="1" Margin="-4,0"/>

        <Grid Grid.Row="4" Grid.ColumnSpan="5">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="*"/>
            <ColumnDefinition Width="10"/>
            <ColumnDefinition Width="200"/>
            <ColumnDefinition Width="10"/>
            <ColumnDefinition Width="150"/>
          </Grid.ColumnDefinitions>
          <Button x:Name="MainButton" Style="{StaticResource Primary}" IsDefault="True"/>
          <Button x:Name="FolderButton" Grid.Column="2" Style="{StaticResource Flat}"/>
          <Button x:Name="LogButton" Grid.Column="4" Style="{StaticResource Flat}"/>
        </Grid>
      </Grid>
    </Grid>
  </Viewbox>
</Window>
'@
$LinuxScript = @'
#!/usr/bin/env bash
# What Fisticuffs Setup does in Ubuntu. The window (window.ps1) starts it next to job.txt:
#
#   make-game-pack.sh probe    as the usual user: who he is, and what an earlier run left
#   make-game-pack.sh make     as root: everything, from the tools to the finished folder
#   make-game-pack.sh stop     as root: ends a "make" with all it started
#
# job.txt: the Ubuntu user, the disc image, title update 2 and the folder to fill (Windows
# paths; the files may be empty). The window puts the disc image into the folder itself.
#
# Lines that start with ## are for the window, the rest goes to its log:
#   ##STEP <1 to 6>  ##PERCENT <of the step>  ##DISC  ##UPDATE  ##MISSING <what>
#   ##STOP <why, for the person>  ##DONE
set -uo pipefail

REPO="${FNC_SETUP_REPO:-https://github.com/henroids/fisticuffs}"
API="${FNC_SETUP_API:-https://api.github.com/repos/henroids/fisticuffs/releases/latest}"
PID_FILE=/run/fisticuffs-setup.pid
HERE="$(cd "$(dirname "$0")" && pwd)"
PACKAGE=TU_12K228L_000000C000000.00000000000G3

# The drivers of the tests (docs/TESTS.md): name in the folder, address, SHA-256.
DRIVERS=(
    "Adreno 740 (AYN Thor) - Turnip Gen8 V39.zip"
    https://github.com/StevenMXZ/Adreno-Tools-Drivers/releases/download/v39/Turnip_Gen8_V39.zip
    572e415c11b636ea2a4c4968c60a9b24e459302549c8ea38e814dbd07e40654d
    "Adreno 722 (Retroid Pocket Duo) - Turnip Duo v5.1.zip"
    https://github.com/sherft2607/turnip-adreno722-duo/releases/download/5.1/Turnip-Duo-v5.1.zip
    f8d7ff8abb0493d1b4ba99094509548f97d944682fabe504c08192707f9ad11e
)

stop() { printf '##STOP %s\n' "$*"; exit 1; }
step() { printf '##STEP %s\n' "$1"; }
percent() { printf '##PERCENT %s\n' "$1"; }

probe() {
    local version
    version="$(. /etc/os-release && echo "$VERSION_ID")"
    echo "##VERSION $version"
    echo "##USER $(id -un)"
    if [ -f "$HOME/fisticuffs/dist/game/default.xex" ] && [ -f "$HOME/fisticuffs/dist/game/default.xexp" ]; then
        echo "##GAME"
    fi
}

stop_running() {
    local pid
    pid="$(cat "$PID_FILE" 2> /dev/null)" || return 0
    # Only if that number is still our own, and not something newer.
    if [ -n "$pid" ] && grep -qa make-game-pack "/proc/$pid/cmdline" 2> /dev/null; then
        pkill -TERM -s "$pid"
        for _ in 1 2 3 4 5 6; do
            pgrep -s "$pid" > /dev/null || break
            sleep 0.5
        done
        pkill -KILL -s "$pid"
    fi
    rm -f "$PID_FILE"
}

as_user() { runuser -u "$user" -- env HOME="$home" USER="$user" LOGNAME="$user" "$@"; }

# Installs what is missing. Its progress is <from> to <to> percent of the step.
install_packages() {
    local from="$1" to="$2" package missing=() line share
    shift 2
    for package in "$@"; do
        [ "$(dpkg-query -W -f='${Status}' "$package" 2> /dev/null)" = "install ok installed" ] || missing+=("$package")
    done
    [ "${#missing[@]}" -gt 0 ] || return 0
    echo "Installing: ${missing[*]}"
    export DEBIAN_FRONTEND=noninteractive
    dpkg --configure -a
    apt-get update -q || return 1
    while IFS= read -r line; do
        case "$line" in
            dlstatus:*|pmstatus:*)
                share="$(cut -d: -f3 <<< "$line")"
                share="${share%%.*}"
                [[ "$share" =~ ^[0-9]+$ ]] || continue
                [ "${line%%:*}" = dlstatus ] && share=$((share / 2)) || share=$((50 + share / 2))
                percent $((from + share * (to - from) / 100))
                ;;
            '##EXIT 0') return 0 ;;
            '##EXIT '*) return 1 ;;
            *) echo "$line" ;;
        esac
    done < <(apt-get install -y -q -o APT::Status-Fd=1 "${missing[@]}" < /dev/null 2>&1; echo "##EXIT $?")
    return 1
}

# Turns what the build says into steps and percentages. The reason of a failure ends up in $reason.
build() {
    local line shown=-1 now from=0 share=100 status=1
    reason=""
    while IFS= read -r line; do
        case "$line" in
            '##EXIT '*) status="${line#'##EXIT '}"; continue ;;
            '=== ['*'] 2/5 '*) step 2; from=0 share=100 ;;
            '=== ['*'] 3/5 '*) step 3; from=5 share=75 ;;
            '=== ['*'] 4/5 '*) step 4; from=0 share=100 ;;
            '=== ['*'] 5/5 '*) step 5; from=0 share=45 ;;
            'default.xex is the supported version') echo "##DISC"; percent 60 ;;
            'default.xexp is title update 2') echo "##UPDATE"; percent 100 ;;
            '==> Recompiling the game'*) percent 82 ;;
            '==> Fetching the Android command-line tools') percent 5 ;;
            '==> Accepting the Android SDK licences'*) percent 20 ;;
            '==> Fetching the Android NDK'*) percent 45 ;;
            '==> Building the game library') from=45 share=52 ;;
            '!!! '*) reason="${line#'!!! '}" ;;
            'FAILED: '*) reason="${line#'FAILED: '}" ;;
            *'No space left on device'*) reason="no space" ;;
            *'Could not resolve host'*|*'Temporary failure in name resolution'*) reason="no internet" ;;
            *Killed*|*'signal 9'*|*'out of memory'*) reason="no memory" ;;
        esac
        if [[ "$line" =~ ^\[([0-9]+)/([0-9]+)\] ]]; then
            now=$((from + share * BASH_REMATCH[1] / BASH_REMATCH[2]))
            [ "$now" = "$shown" ] || percent "$now"
            shown="$now"
        fi
        echo "$line"
    done < <(as_user env FNC_SETUP=1 bash "$home/fisticuffs/scripts/build.sh" "$@" < /dev/null 2>&1; echo "##EXIT $?")
    return "$status"
}

why() {
    case "$1" in
        *'different version of the game'*|*'not the supported version'*)
            echo "This disc image is another version of the game. Only Fight Night Champion (USA, Europe), the disc version, works." ;;
        *'no default.xex'*) echo "This isn't the disc image of an Xbox 360 game, or it is damaged." ;;
        *'title update 2'*) echo "The file you picked for title update 2 is another update." ;;
        'no space') echo "Drive C: is full. Free some space and start again. What is finished stays." ;;
        'no internet') echo "Ubuntu has no internet. A VPN can be the reason. Restart the PC and start again. What is finished stays." ;;
        'no memory') echo "Ubuntu ran out of memory. Close other programs and start again. What is finished stays." ;;
        '') echo "The build stopped. The reason is near the end of the log. Starting again often helps." ;;
        *) echo "The build stopped: $1" ;;
    esac
}

# Puts <address> at <file> if it has the right SHA-256.
fetch() {
    local address="$1" file="$2" sum="$3"
    [ "$(sha256sum < "$file" 2> /dev/null | cut -d' ' -f1)" = "$sum" ] && return 0
    if curl -fsSL --retry 3 -o "$file.part" "$address" &&
            [ "$(sha256sum < "$file.part" | cut -d' ' -f1)" = "$sum" ]; then
        mv -f "$file.part" "$file"
    else
        rm -f "$file.part"
        return 1
    fi
}

fill_folder() {
    local folder="$1" i number="" address="" sum="" pack="$home/fisticuffs/dist/Fisticuffs-game.zip"
    mkdir -p "$folder/Driver" && cp "$pack" "$folder/Fisticuffs-game.zip.part" &&
        mv -f "$folder/Fisticuffs-game.zip.part" "$folder/Fisticuffs-game.zip" || return 1
    percent 10
    read -r number address sum < <(curl -fsSL --retry 3 "$API" | python3 -c '
import json, sys
release = json.load(sys.stdin)
for asset in release["assets"]:
    if asset["name"].endswith(".apk"):
        print(release["tag_name"].lstrip("f"), asset["browser_download_url"], asset["digest"].partition(":")[2])
        break')
    if [ -n "$sum" ] && fetch "$address" "$folder/Fisticuffs-$number.apk" "$sum"; then
        # An older one from the last time would only confuse.
        find "$folder" -maxdepth 1 -name 'Fisticuffs-[0-9]*.apk' ! -name "Fisticuffs-$number.apk" -delete
    else
        echo "##MISSING app"
    fi
    percent 25
    for ((i = 0; i < ${#DRIVERS[@]}; i += 3)); do
        fetch "${DRIVERS[i + 1]}" "$folder/Driver/${DRIVERS[i]}" "${DRIVERS[i + 2]}" || echo "##MISSING driver"
    done
    percent 35
    {
        echo "FISTICUFFS: WHAT TO DO NOW"
        echo
        echo "1. Copy this whole folder to your device, for example into its Download folder."
        echo "   A memory card has to be formatted as exFAT, because the disc image is so big."
        echo "   Is your disc image (.iso) not in here? Copy it to the device, too. It is only"
        echo "   needed the first time."
        echo "2. On the device, open the folder and tap Fisticuffs-...apk to install the app."
        echo "   Android asks whether this source may install apps. Allow it."
        echo "3. Open Fisticuffs, tap \"Allow file access\" and turn it on."
        echo "4. \"Select game pack (.zip)\": pick Fisticuffs-game.zip."
        echo "5. \"Select disc image (.iso)\": pick your disc image. It takes some minutes."
        echo "6. \"Driver\", \"Add (.zip)\": pick the one for your device from the folder Driver."
        echo "   Another Adreno 740 device: the one of the AYN Thor. Another chip: try without."
        echo "7. Tap Play. The first start takes longer."
        echo
        echo "On the Retroid Pocket Duo, set the screen to 60 Hz in Android's settings."
        echo "Afterwards you can delete this folder from the device."
        echo
        echo "Don't share this folder: the game pack contains code of your copy of the game."
        echo "Help: https://github.com/henroids/fisticuffs/blob/main/docs/INSTALL.md"
    } | sed 's/$/\r/' > "$folder/Read me first.txt"
}

make() {
    local job=() user home iso update folder source="" packages=() source_name
    echo "$$" > "$PID_FILE"
    trap 'rm -f "$PID_FILE"' EXIT
    mapfile -t job < <(tr -d '\r' < "$HERE/job.txt")
    user="${job[0]}" iso="${job[1]}" update="${job[2]}" folder="${job[3]}"
    home="$(getent passwd "$user" | cut -d: -f6)"
    [ -n "$home" ] || stop "Ubuntu has no user named $user."
    folder="$(wslpath -u "$folder")" && [ -d "$folder" ] || stop "Ubuntu can't open the folder for the result."
    if [ -n "$iso" ]; then
        iso="$(wslpath -u "$iso")" && head -c 1 "$iso" > /dev/null 2>&1 ||
            stop "Ubuntu can't open your disc image. Put it on drive C: (not on a network drive) and pick it again."
    fi

    step 1
    install_packages 0 10 git ca-certificates || stop "The tools couldn't be installed. Is the PC online? Start again to go on."
    if [ ! -d "$home/fisticuffs/.git" ]; then
        [ ! -e "$home/fisticuffs" ] || stop "In Ubuntu there is another folder named fisticuffs. Rename it and start again."
        as_user git clone "$REPO" "$home/fisticuffs" 2>&1 || stop "The project couldn't be downloaded. Is the PC online? Start again to go on."
    elif ! as_user git -C "$home/fisticuffs" pull --ff-only 2>&1; then
        echo "The project couldn't be brought up to date. Going on with the one that is there."
    fi
    [ -f "$home/fisticuffs/scripts/packages.txt" ] || stop "The project in Ubuntu is too old and couldn't be updated. Is the PC online?"
    percent 15
    read -r -d '' -a packages < "$home/fisticuffs/scripts/packages.txt"
    install_packages 15 100 "${packages[@]}" || stop "The tools couldn't be installed. Is the PC online? Start again to go on."
    percent 100

    if [ -n "$update" ]; then
        source="$(wslpath -u "$update")"
        as_user mkdir -p "$home/fisticuffs/dist"
        # tools/title_update.py goes by the name.
        rm -f "$home/fisticuffs/dist/$PACKAGE" "$home/fisticuffs/dist/title-update.zip"
        case "${source,,}" in
            *.zip) source_name=title-update.zip ;;
            *) source_name="$PACKAGE" ;;
        esac
        cp "$source" "$home/fisticuffs/dist/$source_name" && chown "$user" "$home/fisticuffs/dist/$source_name" ||
            stop "Ubuntu can't open your title update 2. Put it on drive C: and pick it again."
    fi
    build ${iso:+"$iso"} || stop "$(why "$reason")"

    step 6
    fill_folder "$folder" || stop "The folder couldn't be filled. Is drive C: full?"
    echo "##DONE"
}

case "${1:-}" in
    probe) probe ;;
    make) stop_running; exec setsid --wait bash "$0" session ;;
    session) exec 2>&1; make ;;
    stop) stop_running ;;
    *) sed -n '2,6p' "$0"; exit 1 ;;
esac
'@
$Fonts = @{
    'SetupLed.ttf' = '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'
    'SetupPixel.ttf' = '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AA0BIgE+AAMAAQQJAA4ANgJgAEMAbwBwAHkAcgBpAGcAaAB0ACAAMgAwADAAMQAgAFQAaABlACAAUwBpAGwAawBzAGMAcgBlAGUAbgAgAFAAcgBvAGoAZQBjAHQAIABBAHUAdABoAG8AcgBzACAAKABoAHQAdABwAHMAOgAvAC8AZwBpAHQAaAB1AGIALgBjAG8AbQAvAGcAbwBvAGcAbABlAGYAbwBuAHQAcwAvAHMAaQBsAGsAcwBjAHIAZQBlAG4AKQBTAGUAdAB1AHAAIABQAGkAeABlAGwAUgBlAGcAdQBsAGEAcgBWAGUAcgBzAGkAbwBuACAAMQAuADAAMAAxADsAIAB0AHQAZgBhAHUAdABvAGgAaQBuAHQAIAAoAHYAMQAuADgALgA0AC4ANwAtADUAZAA1AGIAKQBTAGUAdAB1AHAAUABpAHgAZQBsAFQAaABpAHMAIABGAG8AbgB0ACAAUwBvAGYAdAB3AGEAcgBlACAAaQBzACAAbABpAGMAZQBuAHMAZQBkACAAdQBuAGQAZQByACAAdABoAGUAIABTAEkATAAgAE8AcABlAG4AIABGAG8AbgB0ACAATABpAGMAZQBuAHMAZQAsACAAVgBlAHIAcwBpAG8AbgAgADEALgAxAC4AIABUAGgAaQBzACAAbABpAGMAZQBuAHMAZQAgAGkAcwAgAGEAdgBhAGkAbABhAGIAbABlACAAdwBpAHQAaAAgAGEAIABGAEEAUQAgAGEAdAA6ACAAaAB0AHQAcABzADoALwAvAHMAYwByAGkAcAB0AHMALgBzAGkAbAAuAG8AcgBnAC8ATwBGAEwAaAB0AHQAcABzADoALwAvAHMAYwByAGkAcAB0AHMALgBzAGkAbAAuAG8AcgBnAC8ATwBGAEwAAwAAAAAAAP+cADIAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAH//wAPAAEAAAAMAAAAAAAAAAIAAgABACMAAQAlADQAAQABAAAACgAcAB4AAURGTFQACAAEAAAAAP//AAAAAAAAAAEAAAAKABwAHgABREZMVAAIAAQAAAAA//8AAAAAAAA='
    'SetupText.ttf' = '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AAAAAAAAAAAAAAAAAAD/8wAAAAAAAAAA/+IAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+z/4v/2AAAAAAAAAAAAAAAA/+kAAP/8//T/4gAAAAAAAP/UAAAAAAAAAAAAAP/rAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/6AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//kAAAAAAAAAAAAAAAAAAAAAAAD//P/2AAD/9v/o//j/5gAA//YAAP/9AAAAAP/8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/2AAAAAAAAAAD/9QAAAAAAAAAAAAAAAAAA/+gAAAAAAAD/9wAAAAAAAAAA/4gAAAAA//gAAAAAAA8AAP/sAAAAAAAA/8cAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/8v/0AAAAAP/4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/3AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/+f/4AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//cAAAAAAAD/9gAAAAAAAAAA/+0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/xgAAAAAAAP++AAAAAP/4AAD//f/F////9gAA//gAAP/2AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD//wAAAAAAAP/4AAAAAAAA//7/8QAAAAD//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/yAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+wAAAAAAAAAAAAAAAAAAAAAAAP/j//0AAP/4AAD//AAAAAAAAAAAAAD/+v/5AAAAAP/5/9QAAAAAAAAAAAAAAAD/+QAAAAAAAAAA//cAAAAAAAD/swAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA//AAAAAAAAD/9f/H//wAAAAAAAAAAAAA//IAAP/5AAD//v/d/8gAAP/t/5MAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD/+f/sAAAAAP/b//H/9wAA/9z/zAAA//gAAP/6AAD/9f/d//EAAAAAAAD/zAAAAAAAAP+z//n/8wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/jAAD/7f/o//QAAP/7AAAAAAAAAAD/6gAA//v/9//lAAAAAAAA/9P/+AAAAAAAAAAA//EAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/98AAAAAAAD/9AAAAAAAAAAAAAAAAAAA//IAAAAAAAAAAP/bAAAAAAAAAAAAAAAAAAD//AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgAKAAIAIQAAACMAKwAgAC0ALwApADEAMwAsADUANgAvADgAQAAxAEIAQgA6AEkATQA7AFAAUABAAFMAVABBAAEAAgBTAAMAHQATAAEABAArABQABgAGABUAIAAOAAYABgABACwAAQAPAAoAFgACAC0AGgAuAA0AFwAFAAAAAAAJAAAAIwAAAAcACAAIAB8ACQAHAAcAAAAAAAAAEQALABkAAAAMABwALwAAABIAHgAAACoAKQAlACQAKAAnACIAJgAhAAAAIQAAAAAAAAAAAAAAAAAQABAAEAAbABsAAAAAABsAAAAAABgAGAABAAIAUwAGAAcAAgAHAAAAAAACAAAAAAATAAAAAAAAAAAAAgAAAAIAAAAMABEABAAjABQAJAAPABUABQAJAAEAAQABAAoAAQAJAAsACwAJAAkACAAIAAEACAABAAgADQAKAAMADgAYACUAAwAXABkAHgAiACEAHAAAACAAHwAbAB0AAAAaAAAAGgAAAAAAAAAAAAAAEAAQABAAFgAWAAAAAAAWAAAAAAASABIAAQAAAAoAJgAoAAJERkxUAA5sYXRuABgABAAAAAD//wAAAAAAAAAAAAAAAAABAAEACAABAAAAFAABAAAAHAACd2dodAEAAAAAAgADAAAAAgECAZAAAAK8AAAAAA=='
}
$GloveRows = @(
    '....##########....',
    '...############...',
    '..##############..',
    '..###############.',
    '...##############.',
    '.###.#############',
    '####.#############',
    '####.#############',
    '#####.##########.#',
    '######.########.##',
    '#######........###',
    '.#################',
    '.################.',
    '..###############.',
    '..###############.',
    '...#############..',
    '....###########...',
    '..............#...',
    '....#.#######.#...',
    '....#.#######.#...',
    '....#.#######.#...',
    '....#.........#...',
    '....###########...',
    '.....#########....'
)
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
