# fleet — notes for Claude

`fleet` provisions, audits and triages a fleet of personal and company
computers. This repository is the **tool**, and it is **public**. Read
`docs/decisions.md` before changing anything structural, and `docs/roadmap.md`
for what is built and what is next.

## Hard rules

- **Public repo: nothing personal.** No repository names, client names, file
  paths, hostnames, emails or machine details from a real machine. Examples must
  be synthetic. Real findings go in a private data repo.
- **Identity is never committed** in any repo that follows the data-repo contract.
- **`sweep` is read-only.** It must never commit, push, create repositories, or
  modify a working tree, and must never output the contents of a secret file —
  only its path. `test/run` asserts both.
- **Remediation is a separate command from detection.** Do not add a `--fix` to
  `sweep`.
- **POSIX `sh` only** for `bin/*`. They run on a Mac before anything is installed.
  No arrays, `[[`, `local`, or process substitution. Check with `sh -n` and run
  under `dash` as well as `bash`.

## Working here

- Run `sh test/run` before every commit. It builds fixture repos and needs only
  `git`; no macOS, no network. Add a test with every behaviour change — the two
  most expensive bugs so far (a dropped JSON field; ssh auth failures scored as
  deleted repos) were both only found by running against real data, then pinned
  with a test.
- Prefer finding bugs by running the code against a fixture over reading it.
- When a test needs an ssh remote, use a host that is not `github.com`: some
  environments rewrite `git@github.com:` to https and a stub never runs.

## Where things are

    bin/sweep           find repos holding work that exists nowhere else
    test/run            fixtures and assertions for sweep
    docs/sweep.md       using sweep
    docs/rescue-spec.md the design for rescue (not yet built)
    docs/wipe-checklist.md  generic pre-wipe checklist
    docs/data-repo.md   the contract private data repos must follow
    docs/decisions.md   the design record
    docs/roadmap.md     status and next steps

Data repos are separate and private: `zachheine/fleet-machines` (personal) and
`teamprojects/fleet-machines` (company).

## Environment facts that bite

- A cloud Claude session runs on Linux with no access to anyone's Mac. Anything
  that must touch a real machine (running `sweep` for real, `rescue`) needs a
  local session on that machine. A cloud session can build and test against
  fixtures only. There is no `zsh`, `brew`, `mdls`, `defaults` or `ioreg` in the
  cloud container, so macOS-specific code cannot be exercised there.
- A cloud session can hold repos from only one GitHub owner at a time.
- Skills installed locally (such as `/hub`) are not visible in a cloud session
  unless their repo is attached or the skill is vendored in.
