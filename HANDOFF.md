# Handoff

**State (2026-11-27):** single commit `a6af0ea` (2026-05-18) plus the documentation commit. No
version tag. Nothing is installed anywhere from this tree by CI; `/usr/local/bin/netswitch` on a host
is a manual copy. Open work lives in `docs/OPEN-ITEMS.md`.

## Last change — docs: the bilingual standard

- Added `README.fa.md`, `AGENTS.md`, `HANDOFF.md`, `docs/{OPEN-ITEMS,DECISIONS,ARCHITECTURE}.md` and
  `.github/workflows/docs.yml` (runs `check-docs.py` from `project-standards`); `README.md` rewritten
  from 16 lines to the standard shape, Persian twin is a full translation.
- Recorded the finding that matters: on Ubuntu 24.04 this host's `/etc/apt/sources.list` is a 70-byte
  comment pointing at `ubuntu.sources`, so `ir`/`global` write a file apt does not read and `status`
  prints `apt: (empty)`. `ir`/`global` were **not** run; `bash -n`, the usage exit code and `status`
  were.

## Live decisions

- **One script, no config file.** Mirror lists are the two arrays at the top; do not spread them into
  a `.conf` without a reason the script cannot express.
- **Fastest wins, measured by `curl --connect-timeout 3 -w %{time_connect}`.** A mirror is ordered by
  a number, never by a hand-maintained preference.
- **Backup is created once and never overwritten** (`sources.list.bak`) — "restore" means "back to
  the original", not "undo". **Docker is restarted when active**, so containers stop; switch when idle.
- **`status` stays read-only and root-free** — it is the first command on an unfamiliar host.

## Do not touch

- The `echo`/`stderr` split inside `fastest_mirror` — moving a log line to stdout breaks every
  `$(...)` caller and writes a garbage URL into `sources.list`.
- The single-quoted heredoc in `apt_set` and the `python3 -c` JSON edit — they are the only two places
  where a change in quoting silently produces an invalid file.
- `set -euo pipefail` — without it a failed `curl`/`cp` lets the script continue into a half-written
  source list.

## Where the work stopped

Next concrete step: Ubuntu 24.04 support — write `/etc/apt/sources.list.d/ubuntu.sources` (deb822)
when it exists, keep `sources.list` for older releases, and back up the deb822 file the same way.
Start with `grep -rl 'Suites:' /etc/apt/sources.list.d/` to see what the host actually reads.
