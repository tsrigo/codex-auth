# codex-auth

Manage multiple Codex API auth profiles. Switch between accounts without manually copying files.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/tsrigo/codex-auth/main/codex-auth.sh -o /usr/local/bin/codex-auth
chmod +x /usr/local/bin/codex-auth
```

Or clone and symlink:

```bash
git clone https://github.com/tsrigo/codex-auth.git
ln -s "$(pwd)/codex-auth/codex-auth.sh" /usr/local/bin/codex-auth
```

## Usage

```bash
codex-auth <slot>       # Switch to ~/.codex/auth.json.<slot>
codex-auth list         # List available slots (marks active)
codex-auth current      # Show which slot is active
codex-auth next         # Switch to next slot in numeric order
codex-auth save         # Save current auth.json as a new slot
codex-auth delete <n>   # Delete a numbered slot
```

## How It Works

Profiles live at `~/.codex/auth.json.0`, `auth.json.1`, etc. Switching copies the chosen profile over `~/.codex/auth.json` and backs up the previous one to `auth.json.bak`.
