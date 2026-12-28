# CleanKeyboard

**Free macOS app that disables your keyboard with one click so you can wipe it clean, then turns it back on with a click.**

Anyone can download and use it on their Mac. No account, no install wizard, no tracking.

## Download & install

1. Go to the [**Releases**](../../releases/latest) page and download `CleanKeyboard.zip`.
2. Unzip it and drag **CleanKeyboard.app** into your **Applications** folder.
3. Open it. The first time, macOS may say it can't verify the developer (the app isn't notarized). Right-click the app → **Open** → **Open**.
   If it says the app is "damaged", run this once in Terminal:
   ```
   xattr -dr com.apple.quarantine /Applications/CleanKeyboard.app
   ```
4. When prompted, allow it in **System Settings → Privacy & Security → Accessibility**, then quit and reopen the app.

Requires macOS 11 or later on an Apple Silicon Mac (M1/M2/M3/M4).

## Use

- Click the big button to **lock** the keyboard. Keys you press light up red on the on-screen keyboard but nothing is typed.
- Click it again to **unlock**.
- Emergency unlock: press `⌃ ⌥ ⌘ K` together.

Your mouse and trackpad keep working while locked.

## Build from source

```
./build.sh                                   # ad-hoc signed
SIGN_ID="Apple Development: Name (TEAMID)" ./build.sh   # stable signature (keeps the Accessibility permission across rebuilds)
./build.sh zip                               # also creates CleanKeyboard.zip for a release
```
