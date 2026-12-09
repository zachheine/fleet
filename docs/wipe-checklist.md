# Wiping a Mac: the checklist

What to do before erasing a Mac, ordered by how badly it hurts to miss. It
separates what cannot be recovered from what is merely tedious to rebuild, so
that nothing from the old system is carried over by default.

Run [`bin/sweep`](sweep.md) first; it produces the evidence for the sections on
repositories and secrets.

## 1. Unrecoverable — copy these off

- **Repositories with work that exists nowhere else.** Unpushed commits, stashes,
  local-only branches, uncommitted edits. `sweep` lists them.
- **Files git cannot see**, which `sweep` reports as at-risk: `.env*`, app-signing
  keystores, signing certificates, push certificates, provisioning profiles. An
  app-signing keystore in particular cannot be regenerated; losing it means never
  being able to update that app under its existing identity.
- `~/.ssh/` — private keys, `config` host aliases, `known_hosts`.
- `~/.gnupg/` — commit-signing keys.
- The login keychain. Prefer confirming that the password manager has everything,
  and treat the keychain file as the fallback.
- **2FA seeds and printed recovery codes** for every account that matters.
- **Virtual machines and container data.** Shut VMs down cleanly before copying
  their disk images. For databases in container volumes, dump to `.sql` rather
  than copying the volume.
- **Loose files** in `Desktop`, `Documents` and `Downloads` that never reached a
  sync service.

Copy secrets to **encrypted** storage — an encrypted disk image on a NAS, not a
Desktop folder or a synced one.

## 2. Deactivate before erasing

Licence seats do not release themselves, and this is the one category you cannot
fix after the erase.

- Sign out of Creative Cloud (copy presets first).
- Deactivate node-locked licences — for example document-capture SDKs.
- Sign out of iCloud, turn off Find My, deauthorise the Mac in Music.
- Check CAD, virtualisation and IDE products for standalone licence keys.

## 3. Claude's own files

Conversations, memory and artifacts are stored server-side and follow the
account. On disk:

- `~/.claude/` — settings, agents, skills, commands, plugins, the global
  `CLAUDE.md`, and local session history under `projects/`.
- `~/.claude.json` — MCP server definitions and per-project config.
- `~/Library/Application Support/Claude/claude_desktop_config.json`.
- Per-project `.claude/settings.local.json`, which is usually gitignored — check
  before the repo is removed.

Credentials live in the keychain. Do not migrate them; run `claude` and sign in.
Plugins and skills should be reinstalled from their source marketplaces rather
than copied (see [decisions.md](decisions.md), decision 14). Cloud sessions add
nothing to back up.

## 4. Rebuildable but tedious — keep manifests, not installs

- Shell and tool config: `~/.zshrc`, `~/.zprofile`, `~/.zshenv`, `~/.gitconfig`,
  `~/.config/`.
- `brew bundle dump` to a Brewfile; text lists of global npm packages, gems, pip
  packages and installed Node versions; `code --list-extensions`; the contents of
  `/Applications`.
- Application data that is real work: CAD toolbars, templates and script
  folders; editor settings (or enable settings sync); fonts.
- Mail, Messages and Photos libraries, if not synced from a server.
- Browser profiles and bookmarks.

## 5. Deliberately leave behind

Caches (`~/.cache`, `~/Library/Caches`, `~/.npm/_cacache`), `node_modules`,
version-manager installs (`~/.nvm`), a custom Homebrew prefix, build output
(`DerivedData`, `~/.expo`, `~/.cocoapods`, `~/.swiftpm`), proxy and log
directories, and the Trash. Rot is the point of a clean install.

## 6. Verify before erasing

1. Every synced folder reports **up to date** on every sync account, and there
   are no conflicted files.
2. A full backup exists *and has been opened from a different machine*.
3. The password manager and Apple ID are reachable from a phone.
4. Decide how to reinstall: Recovery, or a bootable USB installer prepared in
   advance.

Only after all of that: erase.
