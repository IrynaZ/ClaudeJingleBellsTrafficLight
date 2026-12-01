# 🔔 Claude Jingle Bells Traffic Light

A small festive pop-up in the corner of your screen whenever **Claude Code** needs your attention, so you can work on something else and still know when it's your turn.

![The three cards](docs/preview.png)

| Card | Icon | When it appears | Sound |
|---|---|---|---|
| 🟢 **Green** | Christmas tree | Claude has finished and it's your turn | soft chime |
| 🟡 **Yellow** | Golden bell | Claude is waiting for you: a permission prompt, a question, or it has sat idle waiting for a reply | alert ding |
| 🔴 **Red** | Red bauble | Claude stopped because of an error (rate limit, connection drop, ...) | error sound |

- The title shows the **project folder name**, so you can tell your Claude windows apart.
- Click a card to close it. Green closes by itself after 8 seconds, yellow and red after 20.
- A new card replaces the old one, so they never pile up.
- It's a small window of its own, not a Windows notification, so **Do Not Disturb / Focus mode won't hide it**.
- It uses **no Claude tokens**. The hooks are plain scripts that Claude Code runs itself.

## Requirements

- Windows 10 or 11 (it uses the built-in Windows PowerShell; nothing else to install)
- [Claude Code](https://claude.com/claude-code) (the terminal app, or the VS Code / JetBrains extension)

macOS and Linux are not supported.

## Install (about 1 minute)

1. **Download the files.** Either use the green **Code → Download ZIP** button on this page and unzip it, or:
   ```powershell
   git clone https://github.com/IrynaZ/ClaudeJingleBellsTrafficLight.git
   ```
2. **Run the installer.** Open PowerShell in that folder and run:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install.ps1
   ```
   A yellow test card appears in the bottom-right corner, so you can see it works.
3. **Restart Claude Code**, or type `/hooks` once in a running session, so it picks up the change.

That's it. The next time Claude finishes a task, you'll see the green tree. 🎄

### What the installer changes

- It copies the scripts and icons to `%USERPROFILE%\.claude\hooks\jingle-traffic-light\`.
- It adds three hooks (`Stop`, `Notification`, `StopFailure`) to `%USERPROFILE%\.claude\settings.json`.
- **Everything else in your settings is kept**, including any hooks you already have, and the old file is saved as `settings.json.bak`.
- Running it again is safe: it updates its own entries and doesn't add duplicates.

## Options

```powershell
# Plain green / yellow / red dots instead of the Christmas icons (for the rest of the year)
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Classic

# Back to the Christmas icons
powershell -ExecutionPolicy Bypass -File .\install.ps1

# Remove everything (your other settings stay as they are)
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Uninstall
```

## Make it your own

The installed files live in `%USERPROFILE%\.claude\hooks\jingle-traffic-light\`:

| What | Where |
|---|---|
| Card texts and sounds | the `$cfg` table near the top of `notify.ps1` |
| Card colours | the `$palette` table in `popup.ps1` |
| How much snow | `-lt 55` in `popup.ps1`: a bigger number means more snow, `0` means none |
| How long cards stay | `8000` / `20000` (milliseconds) in `popup.ps1` |
| Icons | `icons\done.png`, `icons\input.png`, `icons\error.png` (square PNGs with a transparent background, about 128×128) |

You can test a card without waiting for Claude:

```powershell
'{}' | powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.claude\hooks\jingle-traffic-light\notify.ps1" done
```

Use `done`, `input` or `error` at the end to pick the card.

## Troubleshooting

- **No card appears:** restart Claude Code (or type `/hooks`). Then run the test command above. If the test works, Claude Code hasn't loaded the hooks yet.
- **"running scripts is disabled on this system":** you ran `.\install.ps1` directly. Use the `powershell -ExecutionPolicy Bypass -File .\install.ps1` command shown above instead.
- **You hear the sound but see no card:** check that a full-screen app isn't covering the corner.
- **Settings went wrong:** your previous settings are in `%USERPROFILE%\.claude\settings.json.bak`. Copy that file back over `settings.json`.

## Credits

The icons were drawn by ChatGPT. The scripts were written with Claude Code. Happy holidays! ✨
