# fleet

Provision, audit, and triage a fleet of Macs.

`fleet` is a tool with **no opinions**. What to install, for whom, on which
machine lives in a separate private **data repo**. This repo knows *how*; your
data repo knows *what*. See [docs/data-repo.md](docs/data-repo.md) for the
contract between them.

## Status

Early. Enough to take a fresh Mac to "fleet installed, data repo cloned, status visible".

| | |
|---|---|
| **`bin/sweep`** | ✅ find every git repo holding work that exists nowhere else |
| **`bin/bootstrap`** | ✅ fresh Mac → Xcode CLT, Homebrew, `gh`, this tool, your data repo |
| **`bin/register`** | ✅ adopt a Mac into the data repo, keyed by hardware UUID |
| **`bin/scan`** | ✅ inventory a Mac to `inventory.json` — no hostname, name, or account |
| **`bin/plan`** / **`bin/apply`** | ✅ resolve layers + `deny.txt` into a Brewfile; install what is missing (Brewfile only — `defaults.sh` and dotfiles are not applied yet) |
| **`bin/dashboard`** | ✅ local status GUI for one machine or the whole fleet, with drift |
| **`bin/startup`** | ✅ list and manage this Mac's login items and user launch agents (fixed action set, dry-run first) |
| `triage` | decide what carries forward to the next machine; the anti-rot step |
| `doctor` | verify account access rather than grant it |

## Setting up a new Mac

```sh
curl -fsSL https://raw.githubusercontent.com/zachheine/fleet/main/bin/bootstrap -o /tmp/bootstrap
sh /tmp/bootstrap --data-repo zachheine/fleet-machines
~/.fleet/tool/bin/register NAME --profile PROFILE
~/.fleet/tool/bin/apply --dry-run
```

To capture a machine as the basis for a profile, run `bin/scan --write --commit --push`
on it: the inventory lands in the data repo, and the dashboard shows it from any other Mac.

## dashboard

```sh
bin/dashboard            # http://127.0.0.1:8787, this Mac live, others from their last scan
```

Per machine: hardware, scan age, and **drift** — what the plan asks for but is not
installed (*missing*), what is installed but in no layer and not denied
(*untriaged*), and what is denied but present. Binds to localhost only.

On this Mac's page you can also remove login items and disable or enable user launch
agents. The GUI never runs free-form commands: it calls the fixed actions in
`bin/startup`, shows you the exact commands first, and asks before running them.
State-changing requests need a per-run token plus a same-origin, JSON request.
Other machines' pages are read-only — startup items are changed from the Mac itself.
`bin/scan --login-items` records login items into the inventory (opt-in: macOS may
show a one-time "control System Events" prompt).

## sweep

Run this **before** erasing a machine. It is read-only — it never commits,
pushes, creates repositories, or modifies a working tree.

```sh
curl -fsSL -o /tmp/sweep https://raw.githubusercontent.com/zachheine/fleet/main/bin/sweep
chmod +x /tmp/sweep && /tmp/sweep
```

Beyond the usual dirty/unpushed checks it catches three things a `git status`
loop misses: remotes that no longer resolve, gitignored files like `.env` that
git cannot see, and blobs over 95 MB that make a repo unpushable.

Full documentation: [docs/sweep.md](docs/sweep.md).

## Design

Three ideas the rest follows from:

**Inventory is not policy.** Inventory is what `scan` observed and is never
hand-edited. Policy is what you decided. Triage is the step that turns one into
the other, and it is the only place judgment enters.

**A deny list is what stops rot.** Anything neither promoted into a layer nor
explicitly denied shows as *untriaged*. Without somewhere to record "I tried
this and I'm done," you re-triage the same abandoned experiments forever.

**Identity is never committed.** No names, emails, or keys in any layer. That is
what lets the same profile provision a machine for someone who is not you.

## Requirements

POSIX `sh` and `git`. `sweep` runs on a Mac before anything has been installed
on it, which is the point. `scan` and `dashboard` also need `python3`
(stdlib only; it ships with the Xcode Command Line Tools).

## Tests

```sh
test/run
```

Builds fixture repositories covering each case and asserts the expected
severities. `test/data` covers plan resolution, deny precedence, register, scan
and the dashboard API. Runs anywhere with `git` — no macOS required.

## License

MIT
