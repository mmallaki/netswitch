# netswitch — entry point

One bash script that rewrites `/etc/apt/sources.list` and the Docker `registry-mirrors` entry to
switch a host between Iranian and global mirrors. No service, no daemon, no state outside `/etc`.

- Local: `sudo ./netswitch.sh ir|global|status` from the repo — `./netswitch.sh status` needs no root
- Source of truth: **this repo**; the installed copy in `/usr/local/bin/netswitch` is a copy of it
- Read this file first. Open only the file the task names. The tree is five files.

## File map

| path | role |
|---|---|
| `netswitch.sh` | the entire tool: mirror arrays, `fastest_mirror`, `apt_set`, `docker_set_mirrors`, `show_status`, the `case` |
| `README.md`, `README.fa.md` | English front page + full Persian twin |
| `AGENTS.md`, `HANDOFF.md` | this file; current state |
| `docs/` | open items, decisions (with rejected options), architecture |

## Hard rules

1. Every mirror list lives in the two arrays at the top of `netswitch.sh`; nothing hard-codes a URL
   inside the functions. One place to add a mirror.
2. `fastest_mirror` writes to **stderr** and returns one URL on **stdout**. Any new log line goes to
   stderr, or `$(...)` collects garbage and the script writes a broken source list.
3. `set -euo pipefail` stays. A failure inside `apt_set` must stop the run before Docker is touched.
4. Backups are never overwritten: `${APT_SOURCES}.bak` is created only when missing.
5. `status` must stay read-only and root-free — it is the one command safe on a borrowed machine.
6. Never run `ir` or `global` as part of a test. They rewrite `/etc` and restart Docker; verify with
   `bash -n` and `status` instead.
7. Ubuntu ≥24.04 ignores `sources.list` while `ubuntu.sources` exists — a change that claims to
   switch apt must say which file it wrote.

## Adding a mirror

1. Add the URL to `APT_IR_MIRRORS` or `DOCKER_IR_MIRRORS` — nowhere else.
2. `bash -n netswitch.sh`.
3. `./netswitch.sh status` (still read-only) and, on a throwaway host only, `sudo ./netswitch.sh ir`
   then `grep -c '^deb ' /etc/apt/sources.list` → 4.

## Verify (never eyeball a shell script)

```bash
bash -n netswitch.sh        # syntax; proves it parses, not that it is right
./netswitch.sh              # usage text, exit 1
./netswitch.sh status       # read-only: prints apt first line + current Docker mirrors
```

## Traps

- Ubuntu ≥24.04 (deb822): `sources.list` is a one-line comment, apt reads
  `/etc/apt/sources.list.d/ubuntu.sources`; `status` prints `apt: (empty)` and the switch does
  nothing visible.
- No `apt-get update` after switching → `Hash Sum mismatch` on the next install.
- `systemctl restart docker` stops every container on the daemon (no `live-restore`).
- Global mode on a host with no `/etc/docker/daemon.json` writes a file that only contains `{}` —
  harmless, but it looks like damage in `git diff`-less comparisons.
