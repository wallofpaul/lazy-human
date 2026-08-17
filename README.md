# Lazy Human

One-command Windows 11 setup for lazy humans.

## Install

Open **PowerShell** and run:

```powershell
irm https://raw.githubusercontent.com/wallofpaul/lazy-human/main/install.ps1 | iex
```

The installer deliberately avoids the Microsoft Store. It installs a small set of useful developer tools from their official download sources and configures a simple `C:\Code` workspace.

## What it does

- Checks that you're running 64-bit Windows.
- Installs Git for Windows if needed.
- Installs Visual Studio Code if needed.
- Installs PowerShell 7 if needed.
- Installs OpenAI Codex using OpenAI's official Windows installer.
- Creates `C:\Code`.
- Adds a `lazyhuman` helper command.
- Is designed to be safe to run again.

## What it does not do

- No Microsoft Store packages.
- No API keys or credentials.
- No invented Git identity.
- No giant collection of unnecessary developer tools.

## License

MIT
