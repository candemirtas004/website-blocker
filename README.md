# website-blocker

**English** · [Türkçe](README.tr.md)

A macOS website blocker that starts on its own when your Mac boots and is deliberately hard to turn off.

Available in English, Türkçe, Deutsch, Español, Français, Português, Italiano and Русский. You pick the language on first install.

## What it does and how it works

- The `blocker` command keeps a list of sites to block (`/Library/Application Support/WebsiteBlocker/state.json`).
- Sites are blocked through `/etc/hosts`: each one points to `0.0.0.0` and `::`, so the block applies to every browser and app.
- `www.`, `m.` and `mobile.` subdomains are added automatically. Typing `https://www.youtube.com/watch?v=...` saves `youtube.com`.
- A launchd service running as root (`com.websiteblocker.daemon`) starts at boot, restarts if it crashes and rewrites its own section of `/etc/hosts` every 30 seconds. If you edit the hosts file by hand or delete the state file, it puts things back within seconds.
- Only the part between `# >>> website-blocker >>>` and `# <<< website-blocker <<<` is touched. The rest of your hosts file is left alone.

## Install

### Homebrew

```bash
brew install candemirtas004/tap/website-blocker
```

```bash
sudo blocker install
```

Homebrew only puts the `blocker` command on your PATH. `sudo blocker install` asks which language you want, copies the binary to `/usr/local/bin` for the service and starts the service at boot.

To update: `brew upgrade website-blocker`, then `sudo blocker install` again so the service runs the new version. Your list and settings are kept. `brew uninstall` doesn't stop the blocking; use `blocker uninstall` for that.

### From source

You only need the Xcode Command Line Tools (`xcode-select --install` if you don't have them).

```bash
git clone https://github.com/candemirtas004/website-blocker.git
```

```bash
cd website-blocker && ./scripts/install.sh
```

The script builds the project, copies `blocker` to `/usr/local/bin`, asks which language you want and installs the service. It asks for your admin password once. Commands that change things (like adding a site) re-run themselves with `sudo` when needed.

To skip the language prompt: `sudo .build/release/blocker install --lang de`. To change it later: `blocker language` (or `blocker language tr`).

Updating works the same way: pull and run `./scripts/install.sh` again. Your list and settings are kept.

## Commands

| Command | What it does |
|---|---|
| `blocker help` | Shows the command list (`-h`, `-help`, `--help` or plain `blocker` also work) |
| `blocker --version` | Prints the version |
| `blocker install` | Installs the service and starts it at boot |
| `blocker language [code]` | Changes the language (`en`, `tr`, `de`, `es`, `fr`, `pt`, `it`, `ru`) |
| `blocker add <site> ...` | Adds sites, takes effect immediately |
| `blocker add --preset <name>` | Adds a preset group |
| `blocker list` | Lists blocked sites |
| `blocker presets` | Shows preset groups |
| `blocker status` | Service state, pause, pending request and remaining time |
| `blocker pause [min]` | Opens a temporary pause request (default 15, max 30 min) |
| `blocker remove <site>` | Opens a request to remove a site |
| `blocker uninstall` | Opens a request to remove everything |
| `blocker wait` | Shows the countdown again for a pending request |
| `blocker confirm` | Confirms the pending request |
| `blocker cancel` | Cancels the pending request (free) |

Examples:

```bash
blocker add youtube.com instagram.com
```

```bash
blocker add --preset social
```

## Presets

None are added automatically. You choose with `blocker add --preset <name>`.

- `social`: instagram.com, facebook.com, x.com, twitter.com, tiktok.com, reddit.com, snapchat.com, threads.net, linkedin.com
- `video`: youtube.com, youtu.be, twitch.tv, netflix.com, primevideo.com, disneyplus.com, kick.com
- `news`: news.google.com, hurriyet.com.tr, sozcu.com.tr, milliyet.com.tr, sabah.com.tr, ntv.com.tr, bbc.com, cnn.com, nytimes.com, theguardian.com
- `forums`: eksisozluk.com, news.ycombinator.com, donanimhaber.com, technopat.net

## Why it's hard to turn off: the pause / remove / uninstall flow

Adding sites is instant. Anything that loosens the block (pausing, removing a site, uninstalling) goes through three steps. Example:

1. **10:00:** You run `blocker pause 15`. You're asked to write why you're pausing (at least 20 characters). If the reason is too short, no request is opened.
2. **10:00–10:20:** Cooldown. The terminal stays open and prints the remaining time every 5 minutes (20, 15, 10, 5 min left). You can close the terminal: the request and the timer keep going, `blocker status` shows the remaining time and `blocker wait` brings the countdown back. Changed your mind? `blocker cancel` drops the request for free.
3. **10:20:** The terminal beeps, says time is up and goes straight to the confirmation. (If you closed it, run `blocker confirm`.) It shows your reason back to you and gives you a random 40-character text (lowercase letters and digits). You have to type it by hand: pasting is detected and rejected. A wrong key just beeps and is ignored, so a typo never makes you start over. Spaces and case don't matter.
4. **After 10:35:** If you haven't confirmed within the 15-minute window, the request is dropped and you have to start over.

After confirming:

- `pause`: the block lifts for at most 30 min (default 15) and the service puts it back on its own when the time is up.
- `remove`: the site is taken off the list.
- `uninstall`: the hosts section, the service, the settings and the `blocker` command are removed.

Only one request can be open at a time.

## Known gaps

- **Chrome "Secure DNS":** if Chrome (or Firefox) uses DNS-over-HTTPS, it can bypass the hosts file. Turn it off: Chrome → Settings → Privacy and security → Security → "Use secure DNS".
- Anyone with root access can stop the service with `launchctl bootout`. The goal is to make turning it off tedious, not impossible.
- Browsers may keep existing connections cached for a while. If a block doesn't kick in right away, close the tab and reopen it.

## Development

```bash
swift build
```

```bash
swift test
```

Layout:

- `Sources/BlockerCore`: domain cleanup, hosts file, state, confirmation rules and translations (the tested part)
- `Sources/blocker`: command line and service
- `Tests/BlockerCoreTests`: tests

### Adding a language

1. Add a case to `Language` in `Sources/BlockerCore/Localization.swift` with its native name.
2. Add a `[Key: String]` table for it in `Strings` and register it in `Strings.table`.
3. Run `swift test`: it fails if any key is missing or a placeholder (`%@`, `%d`, `%1$d`) doesn't match English.
