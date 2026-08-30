# fleet

Provision, audit, and triage a fleet of Macs.

`fleet` is a tool with **no opinions**. What to install, for whom, on which
machine lives in a separate private **data repo**. This repo knows *how*; your
data repo knows *what*. See [docs/data-repo.md](docs/data-repo.md) for the
contract between them.

## Status

Early. One command works today.

| | |
|---|---|
| **`bin/sweep`** | ✅ find every git repo holding work that exists nowhere else |
| `scan` | inventory a machine — installed packages, apps, launch agents, usage signals |
| `triage` | decide what carries forward to the next machine; the anti-rot step |
| `plan` / `apply` | converge a machine to its profile |
| `doctor` | drift check, and verify account access rather than grant it |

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
on it, which is the point.

## Tests

```sh
test/run
```

Builds fixture repositories covering each case and asserts the expected
severities. Runs anywhere with `git` — no macOS required.

## License

MIT
