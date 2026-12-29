# EliteBinds

![EliteBinds banner](EliteBinds-banner.png)

A Windows tool for managing Elite Dangerous key bindings and checking them against VoiceAttack and Stream Deck.

Unofficial. Not affiliated with Frontier Developments, Elgato or VoiceAttack.

**Status: experimental.** Back up your binds and Stream Deck profiles before editing.

## Install and run

1. Download `EliteBinds.exe`.
2. The file is not code-signed. Right-click it, choose **Properties**, tick **Unblock**, then **OK**. Only do this for a copy you trust.
3. Double-click to run. No installer is needed; it uses the .NET Framework and Windows PowerShell 5.1.

Antivirus software may flag it, because it runs an embedded script and reads key presses while **Press input** is waiting.

## Menus

| Menu | Option | What it does |
|---|---|---|
| File | Open | Load a `.binds` file |
| File | Save Bind | Copy the open file to your save location |
| File | Set binds save location | Choose that location |
| File | Back up all binds | Copy all `.binds` files to a dated folder |
| File | Make binds .bak now | Back up the open file |
| File | Set .bak folder | Where `.bak` files go (binds and Stream Deck) |
| Edit | Edit selected control | Change a bind from lists or by pressing it |
| Edit | Show all controls | Return to the full list |
| Checks | Bind conflicts | Shared inputs within a game mode |
| Checks | Compare binds | Differences between two files |
| Checks | VoiceAttack report | Check a pasted missing-binds report |
| Checks | Stream Deck | Check buttons, empty slots and folder layout |

## Getting started

Your binds are usually in:

    %localappdata%\Frontier Developments\Elite Dangerous\Options\Bindings

Close Elite before editing. Edits save to the open file, after a `.bak` copy is made. Quit Stream Deck before updating its buttons.

## Limitations

- **Press input** does not capture axes or the mouse wheel, and sees joystick buttons 1 to 32 only. Pick others from the lists.
- Stream Deck checks cover built-in Hotkey buttons and the mhwlng Elite Dangerous plugin. VoiceAttack buttons and macros are not checked.
- The VoiceAttack check recognises a limited set of report lines.
- Menu locations and conflict rules are a best judgement and may not be exact. Some shared binds are intentional.

## Building from source

With Mono's `mcs`, from a folder holding all the source files:

    mcs -target:winexe -out:EliteBinds.exe -r:System.Windows.Forms.dll -win32icon:EliteBinds.ico -resource:EliteBinds.cmd,script -resource:EliteBinds.ico,icon -resource:EliteBinds-banner.png,banner EliteBindsLauncher.cs
