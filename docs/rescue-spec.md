# rescue — specification

**Status: specified, not built.** This document is the design for `bin/rescue`,
so that a session on a machine that can actually run it can build it without
re-deriving the reasoning.

`sweep` finds work that exists nowhere else. `rescue` is what you run after
reading its report: it gets that work somewhere safe, proves it arrived, and
only then lets you delete the local copy — one repo at a time.

## Where it must run

On the machine being wiped, from a local session. It needs that machine's
filesystem, its ssh agent, and an authenticated `gh`. A cloud session can build
and test it against fixture repositories, but cannot run it for real: most of the
repos at risk have no remote to clone from, and a cloud container cannot see the
disk. See [decisions.md](decisions.md), decision 13.

## Inputs

`sweep.json` from a run made *with ssh keys loaded*, so that `remote-unverified`
means what it says. `rescue` refuses to start from a sweep whose
`network_checked` is false.

## Per-repo flow

For each repo with a non-clean severity, worst first, one at a time:

1. **Show its state** — remotes, unpushed commits, stashes, dirty files,
   at-risk files. Group duplicates (the same `HEAD` in several places) and offer
   to handle them once.
2. **Choose a destination**, defaulting from the state:
   - *push* to the existing remote, if it is reachable and you can write to it;
   - *create* a private GitHub repo and push, if there is no remote;
   - *bundle* to the NAS with `git bundle create`, for things not worth a repo;
   - *skip*, recorded as a deliberate decision rather than an omission.
3. **Scan for secrets first.** Run `gitleaks` over the history that would be
   pushed. A hit blocks the push and says which commit.
4. **Capture everything git would not push by itself** (next section).
5. **Transfer.**
6. **Verify** (the gate, below).
7. **Record** the result in the ledger.
8. Optionally **remove** the local copy, but only if verified.

Files git cannot see — `.env*`, keystores, certificates — are never pushed. They
go to the encrypted secrets bundle (`rescue --secrets`), which is a separate and
simpler mode: read the at-risk paths from `sweep.json`, copy them into an
encrypted disk image preserving paths, and print a manifest. No git, no network.

## Capturing what `git push` ignores

`git push --all` carries committed branches and nothing else. Stashes, tracked
edits, and untracked files all stay behind. To save them without disturbing the
working tree or the real index:

- **Uncommitted and untracked work.** Build a commit from a throwaway index:
  point `GIT_INDEX_FILE` at a temp file, run `git add -A`, write the tree, and
  `git commit-tree` it with `HEAD` as parent. Store it on a branch named
  `rescue/<date>/wip`. The user's index and files are untouched.
- **Stashes.** Each entry in `git stash list` is already a commit. Give each its
  own branch, `rescue/<date>/stash-<n>`.
- **Branches with no upstream.** Pushed like any other branch.
- **Tags.** Pushed explicitly; `--all` omits them.

`rescue/*` branches are visible in the GitHub UI, which is deliberate: a hidden
custom ref is easy to forget about.

## The verification gate

A push that exited 0 is not proof. The gate is:

1. `git clone --mirror` the destination into a temp directory — a *fresh* clone,
   not the local remote-tracking refs, which only record what git last believed.
2. For every local branch, tag, `rescue/*` branch and stash, confirm the mirror
   has the **same SHA**.
3. Confirm submodules resolve and that LFS objects, if any, are present on the
   server (`git lfs ls-files` against the remote).
4. Record the local `HEAD` and a hash of `git status --porcelain` at the moment
   of verification.

A repo is *verified* only if every check passes. Anything unverified is not
deletable, and the tool says exactly which ref disagreed.

For a bundle destination, the equivalent is `git bundle verify` plus a test
clone from the bundle.

## The delete gate

Deletion is optional, because the whole disk is about to be erased — the
**ledger is the real product**, a trustworthy record of what is safe. When it is
used:

- It refuses unless the repo is verified.
- It **re-checks immediately before deleting**: if `HEAD` or the status hash
  differ from what was verified, the repo changed since and must be re-verified.
- It requires typing the repo's name, not `y`.
- It moves the directory to the Trash by default; `--hard` removes it.
- It handles one repo per invocation of the prompt, never a batch.

## The ledger

Append-only JSON lines at `~/fleet-out/rescue/ledger.jsonl`. One record per
decision: repo path, destination, URL or bundle path, the refs and SHAs
verified, timestamp, and outcome (`verified`, `skipped`, `failed`, `deleted`).
A repo with no ledger entry is, by definition, not safe. Re-running `rescue`
skips verified repos whose state has not changed.

## Things it must handle

- **Repos inside Dropbox.** Their `.git` is being synced as ordinary files, which
  corrupts repos in conflict. Prefer cloning out of Dropbox over deleting in it.
- **Repos over the GitHub blob limit** (95 MB is the threshold `sweep` uses). Send
  these to a bundle; do not attempt the push.
- **Forks and clones of someone else's work** whose remotes are not yours. Pushing
  there fails or, worse, is not what you want; default to skip and say why.
- **A remote that exists but is unreachable for you** (revoked access, deleted
  org). Do not push elsewhere automatically; ask.
- **Worktrees.** A linked worktree shares its parent's history; rescue the parent.
- **Name collisions** when creating repos. Suggest a suffix; never overwrite.

## Tests (to write alongside it)

Against fixture repositories, as `test/run` does for `sweep`: stashes survive, a
dirty working tree is captured without being modified, an untracked file is
captured, a deliberately broken push leaves the repo unverified, a repo changed
after verification is refused at the delete gate, and a repo with a secret in
history is blocked before any push.
