# powerlevel10k-installer

One command to install and configure the [Powerlevel10k](https://github.com/romkatv/powerlevel10k) zsh theme on **macOS** and **Linux**.

## Quick start

With npm:

```bash
npx powerlevel10k-installer
```

With pnpm:

```bash
pnpm dlx powerlevel10k-installer
```

Or install it globally:

```bash
npm install -g powerlevel10k-installer   # or: pnpm add -g powerlevel10k-installer
powerlevel10k-installer
```

Without Node.js:

```bash
git clone https://github.com/thimiraonline/powerlevel10k-installer.git
cd powerlevel10k-installer
./install-p10k.sh
```

## What it does

1. Installs `zsh`, `git` and `curl` if missing (Homebrew on macOS; apt, dnf, yum, pacman, zypper or apk on Linux).
2. Installs Powerlevel10k (Homebrew on macOS, `git clone` into `~/powerlevel10k` otherwise).
3. Installs the recommended **MesloLGS NF** font.
4. Backs up `~/.zshrc`, then adds Powerlevel10k inside clearly marked blocks. Re-running updates the blocks and never duplicates them.
5. Installs the bundled prompt config (`p10k.zsh`) as `~/.p10k.zsh` if you don't already have one.
6. Offers to make zsh your default shell.

## Options

| Option | Description |
| --- | --- |
| `-y`, `--yes` | Answer yes to all prompts (non-interactive) |
| `--no-fonts` | Skip installing the MesloLGS NF font |
| `--no-chsh` | Don't offer to change the default shell |
| `--uninstall` | Remove the blocks this script added to `~/.zshrc` |
| `-h`, `--help` | Show help |

Pass options after the command, e.g. `npx powerlevel10k-installer --yes`.

## After installing

1. Set your terminal font to **MesloLGS NF** (macOS Terminal / iTerm2: Settings → Profiles → Text → Font).
2. Start a new shell: `exec zsh`
3. Customize the prompt any time with `p10k configure`.

## Notes

- If your `~/.zshrc` already loads Powerlevel10k (manually or through Oh My Zsh), the script leaves it unchanged and tells you.
- A timestamped backup (`~/.zshrc.p10k-backup.*`) is made before every change.

## License

MIT. Powerlevel10k and the MesloLGS NF font are by [romkatv](https://github.com/romkatv) and are downloaded from their official repositories.
