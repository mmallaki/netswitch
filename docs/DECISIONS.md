# Decisions

<!-- One entry per decision, newest first. Never rewrite an old entry: if a decision changes,
     add a new dated entry that says which one it replaces. The rejected options are the point —
     they are what stops the same argument from happening again. -->

## `2026-11-27` — Documentation follows the project-standards skeleton

- **Decision:** `README.md` + `README.fa.md`, `AGENTS.md`, `HANDOFF.md`,
  `docs/{OPEN-ITEMS,DECISIONS,ARCHITECTURE}.md`, gated by `check-docs.py` in CI.
- **Why:** the page was 16 lines and the one behaviour that matters on current Ubuntu (the deb822
  switch, which this tool does not do) was invisible.
- **Rejected:** a longer single README — the finding would still be buried; a wiki — outside the
  history the script changes in.
- **Revisit if:** the gate fails on something a reviewer would accept.

## `2026-05-18` — One script, mirror lists as arrays at the top

- **Decision:** `netswitch.sh` is the whole tool; `APT_IR_MIRRORS` and `DOCKER_IR_MIRRORS` are the
  only place a URL exists.
- **Why:** the job is four file writes on one host; a repo with `bin/`, a config parser and tests
  would be larger than the problem, and the value is copying one file to `/usr/local/bin`.
- **Rejected:** an Ansible role — needs a controller and inventory for one host; a `.conf` file —
  another path to lose on a fresh machine.
- **Revisit if:** more than one host needs a different mirror set, which is where a config file
  starts paying for itself.

## `2026-05-18` — Fastest mirror measured, not preferred

- **Decision:** both modes probe with `curl --connect-timeout 3 -w %{time_connect}` and order the
  Docker mirrors fastest-first, keeping the other as fallback.
- **Why:** one Iranian mirror is regularly down or slow from a given ISP; a fixed preference quietly
  doubles install time.
- **Rejected:** a hard-coded first mirror — correct on the author's ISP and wrong on the next one;
  `ping` — ICMP is filtered in enough places that it measures the block, not the mirror.
- **Revisit if:** probing three endpoints on every switch becomes noticeable; then cache the result
  with a timestamp.

## `2026-05-18` — Rewrite the source list instead of editing it

- **Decision:** `apt_set` writes four `deb` lines for `$CODENAME` from scratch, after copying the
  original to `sources.list.bak` once.
- **Why:** `sed` over whatever was there leaves third-party lines pointing at a mirror that does not
  carry them, and produces a file nobody can read.
- **Rejected:** in-place `sed` — silently breaks PPA lines; leaving extra lines in place — the same
  breakage with more noise.
- **Revisit if:** the script starts managing third-party sources, where a rewrite must preserve
  `signed-by` and per-repo files (today it does not, and that is a known limit).

## `2026-05-18` — Restart Docker when it is active

- **Decision:** after writing `daemon.json`, `systemctl daemon-reload && systemctl restart docker` if
  the unit is active; otherwise just report that changes are saved.
- **Why:** `registry-mirrors` is read at daemon start; without a restart the switch appears to work
  and the next pull still goes to the old registry.
- **Rejected:** print the command and let the user run it — the switch then looks broken; `reload` —
  Docker does not re-read `daemon.json` on reload.
- **Revisit if:** the host enables `live-restore`, where a restart stops being disruptive and the
  wording in the output should change.

## `2026-05-18` — Backup once, never overwrite

- **Decision:** `${APT_SOURCES}.bak` is created only when missing.
- **Why:** the only state worth returning to is the distribution's original list; a backup of a
  previous switch is a backup of a file this script wrote.
- **Rejected:** timestamped backup on every run — more files, and it encourages treating the script's
  output as a source of truth.
- **Revisit if:** per-switch history becomes useful for diagnostics, which the open items list.
