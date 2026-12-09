# Roadmap

Where things stand and what is next. Status is as of 2026-12-09. The reasoning
behind the choices is in [decisions.md](decisions.md).

There are two tracks with different clocks, and they should not be mixed.

## Track 1 — back up a machine so it can be wiped

Deadline-bound, mostly mechanical, and it does **not** need `fleet` to be
finished. See the [wipe checklist](wipe-checklist.md).

| Step | Status |
|---|---|
| `bin/sweep` finds repos with work that exists nowhere else | done, 37 tests |
| Re-run `sweep` with ssh keys loaded, so remote results are trustworthy | open |
| `rescue --secrets`: copy keystores, certificates and `.env` files into an encrypted image on the NAS | specified, not built |
| `rescue`: push or bundle each repo, verify, record | specified, not built |
| Resolve stashes and uncommitted work in the repos that have them | open |
| Non-repo items: `~/.ssh`, `~/.gnupg`, keychain, 2FA codes, VM images, container volumes | open |
| Deactivate licences | open |
| Sync services up to date; backup verified from another machine | open |

The first real run is summarised in decisions.md ("What the first real run
taught us"). Per-machine findings belong in the private data repo, not here.

**Next build:** `rescue --secrets`. It is pure copy to encrypted storage with
nothing to decide, so it is the safest and most time-critical piece.

## Track 2 — the fleet strategy

Not started beyond design, and deliberately parked until the machine in front of
us is wiped: nothing here helps with that.

| Piece | Status |
|---|---|
| Data-repo contract ([data-repo.md](data-repo.md)) | drafted |
| `scan`: inventory a machine, including usage signals to rank likely rot | designed |
| `triage`: decide what carries forward; deny list | designed |
| `plan` / `apply`: converge a machine to its profile | designed |
| `doctor`: drift check; verify account access rather than grant it | designed |
| Windows providers | not designed |
| Employee onboarding profile in the company data repo | not started |

**Input needed to go further:** an actual device list — each machine, its OS,
where it lives, and what it is for. Role taxonomy designed without it is
speculation. That list belongs in the private data repo.

Useful signals for `scan` to rank "probably rot" so triage means reviewing thirty
things instead of four hundred: an app's last-used date from Spotlight
(`mdls -name kMDItemLastUsedDate`), invocation counts for command-line tools from
shell history, whether a brew formula is a leaf, and orphaned launch agents.

## Open questions

1. **Homebrew prefix.** Move from a custom `~/.homebrew` to `/opt/homebrew`?
   Recommended: yes. Unanswered.
2. **Secrets.** A password-manager SSH agent with SSH commit signing, or keep
   copying `~/.ssh` and `~/.gnupg`? Recommended: the former. Unanswered.
3. **Implementation language** for the later phases — Go, or JS/TS with a pure-`sh`
   bootstrap in front. Deferred.
4. **Default git identity** when a machine serves two identities. Unanswered; the
   design supports per-directory identity with `includeIf`.
5. **Roles versus profiles** — one level of indirection or two? See decision 6.
6. **FileVault on the headless server.** Deliberate choice needed; see decision 17.

## Housekeeping

- `teamprojects/fleet-machines` has not been seeded. This session could not reach
  that owner's repos. The seed script is in the personal data repo under
  `scripts/`; it refuses to run if the repo already has commits.
- `zachheine/mac-dev-setup` is superseded by this repo and is a candidate to
  archive. Its old notes were reviewed and nothing in them needs migrating.
- Confirm that any actively developed tooling — for example the `claude-hub-plugin`
  repository that provides the `/hub` skill — is fully pushed before a machine is
  erased. It is exactly the kind of repo that would not have shown up as at risk
  until the day it was.
- Decide whether to vendor the `hub` skill into this repo so it travels with the
  project; cloud sessions otherwise cannot see it.
