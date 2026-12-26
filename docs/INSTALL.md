# Installing Fisticuffs, step by step

From nothing to a running game. You don't need to be a programmer: on Windows one file does the PC's part, and
you wait. Plan an evening for the first time. Most of it is the PC working by itself.

**Fisticuffs comes without the game.** No game code, data or files are in this repository or in the app, and there are
no links to any. You bring your own copy, and your PC makes the rest from it, for your own device.

- [How it fits together](#how-it-fits-together)
- [1. What you need](#1-what-you-need)
- [2. Make the game pack on your PC](#2-make-the-game-pack-on-your-pc)
  - [The easy way: Fisticuffs Setup](#the-easy-way-fisticuffs-setup), for Windows
  - [The manual way](#the-manual-way), for Ubuntu, or if you like typing commands
- [3. Copy the files to your device](#3-copy-the-files-to-your-device)
- [4. Set up the app](#4-set-up-the-app)
- [5. The first fight](#5-the-first-fight)
- [Updating](#updating)
- [Settings to start with](#settings-to-start-with)
- [When something goes wrong](#when-something-goes-wrong)
- [Removing it](#removing-it)

## How it fits together

| Part | What it is | Where it comes from |
|---|---|---|
| **The app**, `Fisticuffs-<build>.apk` | Menu, settings, engine. No game in it | [Releases](https://github.com/henroids/fisticuffs/releases) |
| **The game pack**, `Fisticuffs-game.zip` | The game's program, translated for Android | **Your PC makes it** from your disc image and title update 2 |
| **The disc image**, `.iso` | Pictures, sounds, fighters, venues | Your own disc |
| **The driver**, a `.zip` | Makes the graphics chip work with this game | The makers of the Turnip drivers |

The app alone doesn't start a game. It asks for the other parts one after the other.

> [!WARNING]
> Never share the game pack. It contains code of your copy of the game.

## 1. What you need

### The game: exactly this version

| | Needed | Doesn't work |
|---|---|---|
| **Game** | *Fight Night Champion* for **Xbox 360** | The PlayStation 3 version |
| **Region** | **USA, Europe** (one disc for both) | Discs with another program on them. [This check](#a-check-your-game-files) tells you, and Fisticuffs Setup stops at any other |
| **Kind** | The **disc** version, as an `.iso` image of your own disc | The download version, a folder of extracted files, an `.xex` alone |
| **Title update** | **Title update 2** (the game's version 0.0.2.3) | No update, or another one |

- **Why so strict:** the port changes the game's program at fixed places. In any other version these places are somewhere
  else. Both the PC and the app check it, so a wrong version can't do harm: it is refused.
- **Title update 2** is the file `TU_12K228L_000000C000000.00000000000G3`, the name an Xbox 360 gives it. A `.zip` with that file in it works
  as it is. So does the file `default.xexp` from inside it. It has to come from your own console, like the disc.
- **DLC** isn't needed.

### The device

| | |
|---|---|
| **Android** | 13 or newer, 64-bit ARM (all current devices) |
| **Graphics chip** | Adreno (Snapdragon). Tested on Adreno 740 and 722. Mali and others are untested |
| **Free space** | About **14 GB while installing**: 8 for the disc image, 5.5 for the installed game. About **6 GB** afterwards |
| **Controls** | Built-in, or a controller. There are on-screen controls, but nobody has tried them in this version |

It has been tried on three devices: see [the test results](TESTS.md).

### The PC, only for the game pack

| | |
|---|---|
| **System** | Windows 11 with WSL2, or Ubuntu 24.04. Windows 10 with WSL2 should do, too, but wasn't tried |
| **Processor** | 64-bit from Intel or AMD, from about 2013 on (it needs AVX2) |
| **Memory** | 16 GB recommended. The owner's PC gives Ubuntu 7 GB, and that is enough |
| **Free space** | About **30 GB**: 20 for the build, 8 for the disc image |
| **Internet** | For the build tools |

### The driver

Get the package for your chip and don't unpack the `.zip`:

| Device | Driver used in the tests |
|---|---|
| AYN Thor, Sony Xperia 1 V, others with Adreno 740 | **Turnip Gen8 V39**, from [StevenMXZ/Adreno-Tools-Drivers](https://github.com/StevenMXZ/Adreno-Tools-Drivers/releases) |
| Retroid Pocket Duo (Adreno 722) | **Turnip Duo v5.1**, from [sherft2607/turnip-adreno722-duo](https://github.com/sherft2607/turnip-adreno722-duo/releases/tag/5.1). Gen8 V39 works too, a little slower |

Another chip: try the system's own driver first, then a Turnip made for your Adreno number.

## 2. Make the game pack on your PC

There are two ways. **On Windows, take Fisticuffs Setup:** it also gets the app and the drivers, and puts everything for your device into one folder. The manual way is
for Ubuntu without Windows, or if you like typing commands. Both make the same game pack.

### The easy way: Fisticuffs Setup

![Fisticuffs Setup at work: round 3 of 6, 62%, with two gloves that fill up with light](setup.jpg)

1. **Download it:** [Fisticuffs-Setup.cmd](https://github.com/henroids/fisticuffs/releases/latest/download/Fisticuffs-Setup.cmd). It is one small file, and also in the newest
   [release](https://github.com/henroids/fisticuffs/releases/latest), under **Assets**. If your browser warns about it, choose to keep it.
2. **Double-click it.** Does Windows warn you? Click **Run**, or **More info** and then **Run anyway**. That comes up for files from the internet without a paid signature.
3. **Choose your two files.** Click **Game disc** and pick your `.iso`. Title update 2 is found by itself if it is in your Downloads folder; if not, click its corner. A
   glove lights up for each file.
4. **Follow the big green button.** It always shows the next step:

   | The button says | What to do |
   |---|---|
   | **Prepare Windows** | Only on a PC that never had Ubuntu. Press it and say **Yes**. Then restart the PC and open the file again |
   | **Install Ubuntu** | Only if it is missing. A black window opens and asks for a new **user name** (small letters, no spaces) and a **password**. Nothing shows while you type the password, and that is normal. When a line ends in `$`, close the black window |
   | **Make the game pack** | Press it and answer [the question about your disc image](#your-disc-image-in-the-folder). The first time takes one to a few hours. You can use the PC, and it doesn't go to sleep |
   | **Stop for now**, then **Go on** | A break, whenever you like. What is finished stays, also after a restart |
   | **Try again** | Something went wrong, and the window says what. [What to do](#on-the-pc) |
   | **Open the folder** | Done: *Ready to copy*. **Everything is in the folder `Fisticuffs for your device` in your Downloads** |

While it works, the gloves fill with light from the wrist to the top. When they are full, it is done. The six rounds:

| Round | What happens |
|---|---|
| 1. Get the tools | Installs what the build needs, in Ubuntu |
| 2. Read your files | Checks your disc image and title update 2, before the long part |
| 3. Translate the game | Builds the translator and translates the game's program. Long |
| 4. Get Android's tools | Downloads them from Google and accepts [their licences](https://developer.android.com/studio/terms) for you |
| 5. Build the game pack | Makes the program for Android. The longest one |
| 6. Fill the folder | Gets the app and the drivers, and puts everything together |

In the folder are:

| File | What it is |
|---|---|
| `Read me first.txt` | What to do on the device |
| `Fisticuffs-<build>.apk` | The app |
| `Fisticuffs-game.zip` | The game pack |
| `Driver` | The two drivers of the tests: one for Adreno 740 (AYN Thor), one for Adreno 722 (Retroid Pocket Duo) |
| Your `.iso` | Unless you left it out |

Something couldn't be downloaded? Then the window says what, and where to get it. Now go on with [step 3](#3-copy-the-files-to-your-device).

#### Your disc image in the folder

The device needs your disc image once, too. So before it starts, Fisticuffs Setup asks what should happen with it at the end. Changed your mind when it is done? Click
**Game disc** to add it then.

| Choice | What it does |
|---|---|
| **Copy it** | The best choice for most. Your file also stays where it is. On the same drive it takes no extra space, as Windows only gives the file a second name. On another drive it is a real copy |
| **Move it** | The file itself goes into the folder. From another drive, the original is only deleted when the copy is complete. **The folder then has your only disc image**, so don't delete it before you have put the image somewhere safe |
| **Leave it out** | You copy your disc image to your device yourself |

It doesn't change your files, and nothing of yours is uploaded. You can read what it does: the file is plain text, and its sources are in `scripts/installer/`.

> [!NOTE]
> The owner has made a game pack with it on his own PC (December 26, 2026). Ubuntu and earlier builds were there already, so a first time on a PC without them, with the
> installation of Ubuntu, is still untested. [Tell how it went](../README.md#report-a-problem).

### The manual way

#### a. Check your game files

Not required, as the build checks them itself. But it saves you waiting for nothing.

On Windows, open **PowerShell** and put in the path of your file:

```powershell
Get-FileHash "C:\Games\FNC.iso" -Algorithm SHA256
```

| File | Kind of checksum | Has to be |
|---|---|---|
| The `.iso` | SHA-256 | `75e9d3eaa8440a24bfe1052b6e051f2a29df189ddbe854969c1406e31d2e8242` |
| `default.xex`, from the disc | SHA-1 | `498796af783f0d598bbda166b6bc8d518edf8428` (16,887,808 bytes) |
| `default.xexp`, from title update 2 | SHA-1 | `f0b4ee711583f7d34c00f246eb71838a4bfc2783` |

**The `.iso` has another number?** It can still be right: two ways of copying the same disc give different images. What counts is
`default.xex` in it, and the build looks at that one. Just go on; it stops right after installing its tools if the version is wrong.

#### b. Get the PC ready

**On Ubuntu 24.04** go to [c](#c-start-the-build). **On Windows**, install Ubuntu inside Windows, once:

1. Click **Start**, type `powershell`, right-click **Windows PowerShell** and choose **Run as administrator**. Say **Yes**.
2. Copy this line, paste it with a right click, and press Enter:
   ```powershell
   wsl --install -d Ubuntu-24.04
   ```
3. Restart the PC when it asks for it.
4. Open **Ubuntu 24.04** from the Start menu. The first time it asks for a new **user name** (small letters, no spaces) and a **password**.
   While you type the password nothing shows. That is normal. Remember it: the build asks for it once.

You now have a window that ends in `$`. All lines below go in there: copy, right click to paste, Enter.

**Does your PC have 8 GB of memory or less?** Ubuntu gets half of it, which may be too little. Make a file named `.wslconfig` in
`C:\Users\<your name>` with these two lines, then run `wsl --shutdown` in PowerShell and open Ubuntu again:

```ini
[wsl2]
memory=6GB
```

#### c. Start the build

1. **Put title update 2 into your Windows Downloads folder**, as it is or in its `.zip`. The build finds it there. (On Ubuntu without Windows:
   into the folder `dist` of the project, after the next step.)
2. **Get the project.** In the Ubuntu window:
   ```sh
   sudo apt-get update && sudo apt-get install -y git
   git clone https://github.com/henroids/fisticuffs
   cd fisticuffs
   ```
3. **Start the build** with the path of your own disc image, in quotation marks:
   ```sh
   bash scripts/build.sh "/mnt/c/Games/FNC.iso"
   ```
   Ubuntu writes Windows paths another way: `C:\` becomes `/mnt/c/`, and every `\` becomes `/`.

   | In Windows | In Ubuntu |
   |---|---|
   | `C:\Games\FNC.iso` | `"/mnt/c/Games/FNC.iso"` |
   | `D:\Xbox\Fight Night Champion.iso` | `"/mnt/d/Xbox/Fight Night Champion.iso"` |
   | `C:\Users\Sam\Downloads\FNC.iso` | `"/mnt/c/Users/Sam/Downloads/FNC.iso"` |

4. **Type your Ubuntu password** when it asks. Then let it work for one to a few hours, depending on the PC. Keep the window open and the PC
   awake. If you have to stop: start the same line again later, and it goes on where it was.

You see these steps go by:

| Step | What happens |
|---|---|
| `1 Build tools` | Installs what is needed to build |
| `2/5 Game program from your disc` | Has to say `default.xex is the supported version` and `default.xexp is title update 2` |
| `3/5 Recompiled game code` | Builds the translator and translates the game. Long |
| `4/5 Android SDK` | Downloads Google's tools and [accepts their licences](https://developer.android.com/studio/terms) for you |
| `5/5 The game pack` | Makes the program for Android. The longest one |
| `Done` | **`Fisticuffs-game.zip` is in your Windows Downloads folder** |

It says `BUILD FAILED`? See [When something goes wrong](#when-something-goes-wrong).

## 3. Copy the files to your device

**With Fisticuffs Setup:** copy the folder `Fisticuffs for your device`. **By hand:** you need four files on the device:

- [ ] `Fisticuffs-<build>.apk`, the newest from [Releases](https://github.com/henroids/fisticuffs/releases). You can also download it on the device itself.
- [ ] `Fisticuffs-game.zip`, from your Downloads folder
- [ ] your disc image, the `.iso`
- [ ] the driver's `.zip`

**With a cable:** connect the device, pull down its notifications, tap the one about USB and choose **File transfer**. In Windows it shows up in
Explorer. Copy the folder (or the files) into its `Download` folder. Copy rather than move, so that everything is still on the PC if the cable comes loose. **With a memory card:** it has to be formatted as **exFAT**, because FAT32 can't hold a
file as big as the disc image.

## 4. Set up the app

1. **Install it.** On the device, open the `.apk` with the file manager. Android asks whether this source may install apps: allow it, go
   back, and tap **Install**.
2. **Open Fisticuffs.** Tap **Allow file access** and turn it on. The app keeps your saves, settings and logs in a folder named `Fisticuffs`, where you can
   get at them.
3. **Select game pack (.zip):** pick `Fisticuffs-game.zip`. After a moment: *Game pack installed.*
4. **Select disc image (.iso):** pick your disc image. About 5.5 GB are copied, with a counter. Leave the app open. This takes some minutes.
5. **Driver**, in the top row: choose **Add (.zip)** and pick the driver. Its name then shows under **Driver**. Is it the wrong one, tap **Driver** again and
   switch.
6. The app says **Ready to play.** Tap **Play**.

Now you can delete the `.iso` and `Fisticuffs-game.zip` from the device. Keep both on the PC.

## 5. The first fight

- **The first start takes longer,** and the first fight can stutter: the graphics effects are made the first time they are needed. They are
  kept, so the next game runs without that.
- **What is normal:** 30 pictures a second. The game was made for 30. Tap **Show FPS** in the top row to see it.
- **Quit** with **Select + Start** together, or Android's Back.
- **The camera** behind your boxer: **Select**.
- **The referee is in the way?** Tap **Referee** in the top row. He still counts and stops the fight; you just don't see him.
- **Story fighters** are unlocked from the start. Fighters that were paid extras need your own DLC packages.

## Updating

**The app:** tap the build number next to the title. If there is a newer one, tap **Update**. Your game, saves and settings stay.

**The game pack:** hardly ever. If an update needs a new one, the app says so. **With Fisticuffs Setup:** open it again and click **Make the game pack**. It remembers
the game, so it needs no files. **By hand,** in Ubuntu:

```sh
cd ~/fisticuffs
git pull && bash scripts/build.sh
```

Copy the new `Fisticuffs-game.zip` to the device and select it under **Settings › Game pack**. *Works; a newer one can be built on your PC* means
that you may, but don't have to.

**Back to an earlier version:** install its `.apk` from [Releases](https://github.com/henroids/fisticuffs/releases) over the one you have.

## Settings to start with

| Setting | AYN Thor | Retroid Pocket Duo | Sony Xperia 1 V |
|---|---|---|---|
| Driver | Turnip Gen8 V39 | Turnip Duo v5.1 | Turnip Gen8 V39 |
| Frame rate | 30 | 30 | 30 |
| Upscaling | FSR 1 | FSR 1 | FSR 1 |
| Audio buffer | 11 ms | **21 ms** | **21 ms** |
| Screen, in Android's settings | 60 Hz | **60 Hz** | As it comes |
| Profiler (Advanced, Diagnostics) | Off | Off | Off |
| Everything else | As it comes | As it comes | As it comes |

[Why, and what was measured](TESTS.md#best-settings-for-each-device).

What every setting does is in the [settings guide](../README.md#settings-guide).

## When something goes wrong

### On the PC

`fisticuffs-build-log.txt` in your Downloads folder has everything the build said. The reason is near its end. Fisticuffs Setup says it in its window, and
**Try again** goes on with what is finished.

**Fisticuffs Setup:**

| What you see | What to do |
|---|---|
| Nothing opens after the double-click | Right-click the file, **Properties**, tick **Unblock**, **OK**, and open it again. A virus scanner can stop it, too |
| *Ubuntu doesn't start*, with something about virtualization | Switch virtualization on in the PC's BIOS. It is often named Intel VT-x, AMD-V or SVM |
| It asks for Ubuntu again after it was installed | Restart the PC. Then open Ubuntu 24.04 from the Start menu once and see whether it asks for a user name |
| *Ubuntu can't open your disc image* | Put the file on drive C:, not on a network drive |
| It still doesn't work | [The manual way](#the-manual-way) does the same and goes on with what is finished |

**By hand:**

| It says | What to do |
|---|---|
| `Disc image not found` | The path is wrong. Compare it with the table in [c](#c-start-the-build), and keep the quotation marks |
| `This is a different version of the game` | Not the USA, Europe disc version. No other works |
| `There is no default.xex on this disc image` | Not an image of an Xbox 360 game disc, or a damaged one |
| `Title update 2 was not found` or `Put your title update 2...` | Put the file or its `.zip` directly into Downloads, not into a folder in there, and don't rename it |
| `Not title update 2` | It is another update |
| `Killed`, or the window closes while it builds | Not enough memory. Give Ubuntu more ([b](#b-get-the-pc-ready)), or go on more slowly: `JOBS=2 bash scripts/build.sh` |
| `No space left on device` | Free some space on drive C: and start again |
| `Could not resolve host` | No internet in Ubuntu. Run `wsl --shutdown` in PowerShell, open Ubuntu again. A VPN can be the reason, too |
| Something else | Start the same line once more. If it stops at the same place, delete the folder `build` and start again |

### On the device

| What you see | What to do |
|---|---|
| Android doesn't install the `.apk` | An app with the same name from someone else is installed, or the download is incomplete. Download it again |
| *This is not a game pack* | You picked another `.zip`. It has to be `Fisticuffs-game.zip` |
| *This game pack does not match this version of the app* | One of the two is older. Update the app, make the pack again |
| *This disc image is a different game or a different release* | See [the version you need](#the-game-exactly-this-version) |
| *Not enough free space* | It needs 5.5 GB besides the disc image |
| Black screen, or it closes at the start | The driver. Tap **Driver** and try another one, or **System driver** |
| Wrong colours | Switch **Direct picture copies** off, then **Draw the scene once**, both under **Settings › Advanced**, or go through [the whole list](HOW_IT_WORKS.md#changes-that-could-affect-the-picture). Which one helped is worth [a report](../README.md#report-a-problem) |
| The sound crackles | **Settings › Audio buffer**: one step up |
| It gets slow after some minutes | The device is too warm. Give it air, take it out of its case |
| Slow from the start | **Frame rate** at 30, no other app in front or behind, the right driver. Set the screen to 60 Hz in Android's display settings. The app can't do that on the Duo. [Why](TESTS.md#the-duos-slow-spells) |

Still stuck? [Report it](../README.md#report-a-problem) with the zip from **Settings › Export logs to a file**. Never attach the game, the game pack or the title update.

## Removing it

Uninstall the app like any other. That removes the game files. The folder `Fisticuffs` with your saves stays; delete it by hand if you don't
want it any more. On the PC, delete the folder `fisticuffs` in Ubuntu, or all of Ubuntu with `wsl --unregister Ubuntu-24.04`. **That removes everything in it.**
