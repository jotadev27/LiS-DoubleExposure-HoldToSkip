<div align="center">

# ⏭️ Hold to Skip

**Skip cutscenes in _Life is Strange: Double Exposure_ by holding one key for 3 seconds.**

![Game](https://img.shields.io/badge/game-LiS%3A%20Double%20Exposure-f5a623)
![Platform](https://img.shields.io/badge/platform-Steam%20%7C%20Windows-1b2838)
![Requires](https://img.shields.io/badge/requires-UE4SS-6f42c1)

<img src="docs/preview.png" alt="A ring fills around the SPACE key while the text says Skipping in 2" width="800">

</div>

## ✨ What it does

| | |
|---|---|
| ⏱️ **Hold, don't tap** | Hold `Space` for 3 seconds. A short press does nothing, so you never skip by accident. |
| 👀 **Always clear** | A ring fills up while the text counts down: *Skipping in 3… 2… 1…* |
| 🎨 **Looks native** | It uses the game's own button, font and ring. |
| 🌍 **Your language** | English, Spanish, French, German, Italian and Portuguese. Other languages show English. |

The prompt only appears in scenes that can be skipped, never while you are playing.

## 📦 Install

You need the **Steam** version of the game and [**UE4SS**](https://github.com/UE4SS-RE/RE-UE4SS), the free mod loader. The steps below install both.

Close the game, open **PowerShell** and run these commands one by one, in the same window.

**1. Tell PowerShell where the game is** (change the path if yours is different)

> In Steam: right-click the game → *Manage* → *Browse local files*.

```powershell
$game = "C:\Program Files (x86)\Steam\steamapps\common\LifeIsStrangeDoubleExposure"
```

```powershell
$bin = "$game\Chronos\Binaries\Win64"; Test-Path $bin
```

It must print `True`. If it prints `False`, fix the path before you continue.

**2. Install UE4SS** (skip steps 2 and 3 if you already have it)

```powershell
Invoke-WebRequest "https://github.com/UE4SS-RE/RE-UE4SS/releases/download/experimental2/zDEV-UE4SS_v4.0.0-83-gbe802251.zip" -OutFile "$env:TEMP\ue4ss.zip"
```

```powershell
Expand-Archive "$env:TEMP\ue4ss.zip" $bin
```

**3. Turn off the UE4SS developer windows and tools**

```powershell
$ini = "$bin\ue4ss\UE4SS-settings.ini"; (Get-Content $ini) -replace '^(ConsoleEnabled|GuiConsoleEnabled|GuiConsoleVisible)\s*=.*', '$1 = 0' | Set-Content $ini
```

```powershell
$list = "$bin\ue4ss\Mods\mods.txt"; (Get-Content $list) -replace ':\s*1\s*$', ': 0' | Set-Content $list
```

**4. Download this mod**

```powershell
Invoke-WebRequest "https://github.com/jotadev27/LiS-DoubleExposure-HoldToSkip/archive/refs/heads/main.zip" -OutFile "$env:TEMP\holdtoskip.zip"
```

```powershell
Expand-Archive "$env:TEMP\holdtoskip.zip" "$env:TEMP\holdtoskip" -Force
```

**5. Copy it into the game**

```powershell
Copy-Item "$env:TEMP\holdtoskip\*\mod\HoldToSkip" "$bin\ue4ss\Mods" -Recurse -Force
```

Start the game from Steam as usual. That's it! 🎉

<details>
<summary><b>Prefer to do it by hand?</b></summary>

1. Extract UE4SS into `Chronos\Binaries\Win64`, next to `Chronos-Win64-Shipping.exe`.
2. On this page, click **Code → Download ZIP** and extract it.
3. Copy the `mod\HoldToSkip` folder into `ue4ss\Mods`.

You should end up with this:

```text
Chronos\Binaries\Win64\
├── Chronos-Win64-Shipping.exe
├── dwmapi.dll
└── ue4ss\
    └── Mods\
        └── HoldToSkip\
            ├── enabled.txt
            └── Scripts\
                ├── holdskip.dll
                └── main.lua
```

</details>

## 🎮 How to use

1. Wait for the **Hold to skip** prompt in the bottom-left corner.
2. Hold `Space` (or `RB` on a controller) until the ring is full.
3. Release the key before you skip the next scene.

## ⚙️ Settings

Open `ue4ss\Mods\HoldToSkip\Scripts\main.lua` with Notepad and change the first lines:

| Setting | What it changes | Default |
|---|---|---|
| `HOLD_SECONDS` | Seconds you must hold the key | `3.0` |
| `KEYS` | Keys that skip | `Space` and `RB` |
| `LANGUAGE` | Force a language, for example `"es"` | `nil` (game language) |

## 🛡️ Is it safe?

- It runs only on your PC, in a single-player game. **No anti-cheat** was found in the game files.
- It does **not** edit game files or save games, and it does **not** use the internet.
- It calls the skip function that the game already has, and changes a small check **in memory** while the game is open.
- If a game update makes it incompatible, the mod turns itself off.
- All the source code is in this repository.

This is an unofficial fan mod, so no one can promise zero risk.

## ✅ Tested

| | Status |
|---|---|
| Steam, keyboard, Chapter 1 | ✅ Works |
| English, Spanish, French, German | ✅ Works |
| Italian, Portuguese | ⚪ Included, not tested |
| Controller, other chapters | ⚪ Not tested |
| Epic Games, Xbox app | ⚪ Not tested |

## 🧯 Problems?

- **No prompt?** Some scenes can't be skipped. Check that the folders match the tree above.
- **Still nothing?** Open `ue4ss\UE4SS.log` and look for `[HoldToSkip]`. Remove your Windows user name from the log before you share it.
- **Game won't start?** Uninstall the mod and check that the game opens without it.

## 🗑️ Uninstall

Remove only this mod:

```powershell
Remove-Item "$bin\ue4ss\Mods\HoldToSkip" -Recurse
```

Or remove UE4SS too, **with every other mod that uses it**:

```powershell
Remove-Item "$bin\ue4ss", "$bin\dwmapi.dll" -Recurse
```

If you opened a new PowerShell window, run step 1 again first.

## 🔧 Build it yourself

`holdskip.dll` is already included. To compile it, install Visual Studio with C++ and run:

```powershell
.\src\build.bat
```

## 📄 License

[MIT](LICENSE). It covers this mod only, not the game or its artwork shown in the screenshot.

## 🙏 Credits

Made possible by [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS).

<sub>Not affiliated with or endorsed by Square Enix or Deck Nine. Life is Strange is a trademark of its owner. No game files are included.</sub>
