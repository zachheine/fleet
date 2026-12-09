# Decisions

The design record for `fleet`: what was decided, why, and what was considered
and rejected. Written so that someone who was not in the original conversation
can tell a deliberate choice from an accident. Status is as of 2026-12-09.

Each entry is marked **decided** (the owner chose it), **recommended** (proposed
and not yet answered), or **deferred** (consciously postponed).

## Shape of the system

### 1. A public tool and private data repos — decided

`fleet` (this repo, public) contains the tool and nothing about any person or
company. What to install, for whom, on which machine lives in a **data repo**:

| Repo | Visibility | Holds |
|---|---|---|
| `zachheine/fleet` | public | the tool, docs, tests |
| `zachheine/fleet-machines` | private | one person's machines, inventories, triage decisions |
| `teamprojects/fleet-machines` | private | company machines and employee onboarding |

*Why.* A freshly erased Mac has no keys and no credentials, so whatever holds
the bootstrap must be fetchable with a bare `curl` — it has to be public.
Inventories do the opposite: they list installed apps, repository paths and
client names, so they must be private. The two requirements cannot share a
repo. Two data repos exist because the company one needs collaborators and the
personal one must never have any.

*Rejected.* One private repo. It works, but the very first step on a new
machine would then need credentials, which is the step most likely to be done
while tired and half-migrated.

### 2. Inventory is not policy — decided

*Inventory* is what a scan observed on a machine. It is generated and never
edited by hand. *Policy* is what you decided should be there. *Triage* is the
only step that turns one into the other, and it is where judgment enters.

Triage has four outcomes, not two: promote to **base** (every machine), promote
to a **role** (machines tagged for it), keep on **this machine only**, or
**never**. See decision 3.

### 3. A deny list is the anti-rot mechanism — decided

Anything neither promoted nor denied is *untriaged*. Without somewhere to write
"I tried this and I'm done", the same abandoned experiments resurface on every
scan. `deny.txt` is accumulated judgment, and it wins over every layer.

### 4. Identity is never committed — decided

No names, emails, signing keys, tokens or account handles in any repo. Identity
is entered once by `fleet init` into `~/.config/fleet/identity.toml`. This is
what lets one profile provision a machine for someone who is not its author —
the employee-onboarding case.

### 5. Machines are keyed by hardware UUID, not hostname — decided

Hostnames are regenerated on reinstall; a UUID survives. A reinstalled machine
is then deliberately re-adopted instead of silently appearing as a new one.

### 6. Layers: base, roles, profiles, machine — decided (open question)

Resolution order is base, then profile roles, then profile additions, then
machine overrides, with `deny.txt` beating everything. See
[data-repo.md](data-repo.md).

*Open.* Roles and profiles are two levels of indirection, which may be one too
many for a handful of machines. They are kept because the employee case wants a
reusable `dev` role. Revisit if profiles turn out to be one-to-one with roles.

## Scope and mechanism

### 7. Unify the knowledge, not the mechanism — decided

The real fleet is Mac laptops and minis, Windows laptops and desktops at two
sites, a NAS, and iPads. One tool cannot provision all of them.

- **Shared across every device:** the inventory, the repo-safety layer, the
  decision record.
- **Per-platform on purpose:** `brew`, `mas`, `defaults` on macOS; `winget` and
  PowerShell on Windows. Same data repo, different providers.
- **The NAS is inventoried and backed up, never provisioned.** It is a service
  host; its configuration lives in its own admin interface.
- **iPads are out of scope for now.** No shell or package manager exists to
  script. `cfgutil` and `.mobileconfig` profiles are the only real surface, and
  MDM is the proper tool if it ever matters.

*Why.* Abstracting over macOS and Windows buys indirection with no reuse. A
smaller claim — "one place that knows what every device has and why" — survives
contact with a Windows desktop; "one tool manages everything" does not.

`sweep` is already cross-platform (POSIX `sh` and `git`) and runs under WSL or
Git Bash unchanged. `scan` and `apply` as first designed are macOS-only.

### 8. Orchestrate, do not reimplement — decided

The tool never installs software itself. It shells out to `brew bundle`,
`mise`, `mas`, `defaults`, `dockutil`, `git` and `gh`. What it owns is what no
off-the-shelf tool does: reading the machine, holding the inventory / policy /
deny-list model, computing diffs, and rendering triage. A bespoke package
manager is a liability in five years; `brew bundle` is not.

### 9. POSIX `sh` for anything that runs before the machine is set up — decided

A virgin Mac has no Node, no Python worth relying on, and no Homebrew — the
thing it is about to install. The bootstrap and `sweep` therefore use POSIX
`sh` and depend only on `git`. They are tested here under `dash` and `bash`,
which also means they run on macOS's old `/bin/bash` 3.2.

### 10. A compiled orchestrator for the later phases — deferred

The recommendation is a single static Go binary serving a local web UI for
triage, with the same binary acting as the CLI. Reasons: it runs on a virgin
machine without a runtime; a localhost UI tunnels over SSH to machines that are
not in front of you; and it avoids the notarization tax of a native app.

This is deliberately deferred. A lighter version exists — scripts, layered
Brewfiles and a static triage page that emits decisions as a file to commit —
with the same data model and much less code. The data model is identical either
way, so nothing built now is wasted by waiting.

## Safety

### 11. `sweep` is read-only, and remediation is a separate step — decided

`sweep` never commits, pushes, creates repositories, or modifies a working tree,
and it reports the *paths* of at-risk files, never their contents. Bulk
auto-pushing years of local experiments is how an API key gets published, so
remediation (`rescue`, see [rescue-spec.md](rescue-spec.md)) is a different
command, with secret scanning in front of every push and a human confirming
each repo.

### 12. Not every repo deserves a GitHub repo — decided

Rot applies to code. The remediation options are: push to the existing remote,
create a private repo and push, `git bundle` to cold storage, or let it go.
Bundling archives without filling a GitHub account with dead experiments.

### 13. Cloud sessions cannot do the backup — decided

A cloud Claude session runs on a Linux container with no path to a Mac's
filesystem, and most repos at risk have no remote to clone from. Anything that
touches the machine being wiped must run on that machine, in a local session,
which also has the user's ssh agent and `gh` login. Remote Control can attach a
cloud session to one folder on a Mac, but never the home directory, which is too
narrow for repos spread across several trees.

## Claude Code and skills

### 14. Install skills from source; never copy them — decided

Plugins and skills are declared, like a Brewfile: which marketplaces and which
plugins. They are not copied as files between machines. Credentials live in the
macOS keychain and are never migrated — run `claude` and log in again. Only a
few files are genuinely machine-specific: `~/.claude/settings.json`, the global
`CLAUDE.md`, and the MCP definitions in `~/.claude.json`. The last keys
per-project config by absolute path, so split the global parts from the
per-project parts rather than copying it whole.

Cloud sessions load skills only from the repositories attached to them. A skill
installed locally (for example `/hub`) does not appear in a cloud session unless
its repo is attached or the skill is vendored into the project.

## Proposed, not yet decided

### 15. Leave `~/.homebrew` for `/opt/homebrew` — recommended

A non-standard prefix forfeits prebuilt bottles, so every formula compiles from
source: hours instead of minutes on a clean install, and some casks fail. A
clean install is the free moment to move.

### 16. A password-manager SSH agent and SSH commit signing — recommended

Keeping private keys on disk means copying them between every machine, which is
both tedious and the riskiest step in the plan. With an agent that serves keys
from a vault, and SSH-format commit signing (`gpg.format ssh`), `~/.ssh` and
`~/.gnupg` stop being migration artifacts at all.

### 17. A server profile for a headless mini — recommended

If a machine is to run unattended: decide FileVault deliberately (an encrypted
boot volume does not return unattended after a power cut), set `pmset` to
disable sleep and restart after power loss, enable Remote Login, and use a mesh
VPN rather than port forwarding. Declare what it runs as workloads in the
profile instead of leaving them as incidental installs.

### 18. Considered and set aside

- **Nix / nix-darwin / home-manager.** Real reproducibility, but a GUI- and
  CAD-heavy fleet still needs Homebrew casks for most apps, and learning Nix
  during a migration is a poor trade.
- **Ansible.** Enterprise machinery for a small problem.
- **chezmoi.** Interesting for per-machine dotfile templating with secrets
  integration; revisit if plain symlinks stop being enough.

## What the first real run taught us

`sweep` was first run on a real machine with 119 repositories. It reported 61 as
critical. That number was wrong, and the reasons are now fixed and tested:

1. **No ssh key was loaded, so every `git@` remote failed authentication and was
   recorded as a deleted repo.** Fifty ssh remotes failed and none succeeded,
   while sixteen of seventeen https remotes succeeded. Forty-one repos were
   flagged for nothing else. An authentication failure now scores as
   `remote-unverified` (5 points) instead of `remote-unreachable` (45), and
   `sweep` warns before it starts if `git@` remotes exist and no keys are loaded.
2. **Over half of the at-risk files were vendor noise** — a virtualenv's
   `credentials.py`, certifi's `cacert.pem`, gRPC's `roots.pem` inside build
   output. Vendored and built trees are now pruned.
3. **A long run must survive a closed terminal.** Output used to be written only
   at the very end, so an interrupted scan left nothing. Work now persists under
   `<out>/.work/` and `--resume` continues it.

After reclassifying by hand, about 26 of the 119 repos needed action. The most
valuable finds were not source code at all: app-signing keystores and signing
certificates sitting untracked, which cannot be regenerated and die with the
disk. A scan for lost *code* that ignores gitignored files misses the most
expensive loss.
