# Open items

<!-- A checklist, not prose. Cheapest first. Each item: what it means, then the file/command.
     `S` < 15 min · `M` half a day · `L` more. Rules (not work) go at the bottom, never as a row. -->

Started here: read `AGENTS.md`, then `HANDOFF.md`, then this file. Last verified 2026-11-27.

## 1) Cheap — `S`

- [ ] **Remind about `apt-get update`.** After `ir`/`global` the on-disk indexes belong to the old
      mirror; print `run: sudo apt-get update` as the last line of both modes. `S` `netswitch.sh`
- [ ] **`status` prints every source line.** It shows only `head -1` of `sources.list`; a switch that
      wrote three mirrors and lost one would look healthy. `S` `show_status`
- [ ] **`--dry-run`.** Print the files and contents that would be written, change nothing; makes the
      script testable without root or `/etc`. `S` `netswitch.sh`
- [ ] **Do not touch Docker when it is not installed.** `docker_set_mirrors` runs `mkdir -p /etc/docker`
      and writes `daemon.json` even on a host without Docker, then prints "changes saved". Skip the
      whole Docker half when `command -v docker` is empty. `S` `docker_set_mirrors`

## 2) Medium — `M`

- [ ] **Ubuntu ≥24.04 deb822 support.** When `/etc/apt/sources.list.d/ubuntu.sources` exists, write it
      (`Types: deb`, `URIs:`, `Suites: ${CODENAME} ${CODENAME}-updates …`, `Components:`) instead of
      `sources.list`, and back it up once. Without this the tool is decorative on current Ubuntu. `M`
      `netswitch.sh`, `apt_set`
- [ ] **Timestamped backups.** `sources.list.bak` from the first run forever; `sources.list.bak.$(date +%F-%H%M)`
      keeps a per-switch history and makes "undo the last switch" possible. `M`
- [ ] **Test matrix on 22.04 and 24.04, with Docker and without.** A throwaway container or VM per
      release: `bash -n`, `ir`, `grep` the file, `global`, `docker info`. Record the result per
      release in `README.md`. `M`

## 3) Large — `L`

- [ ] **Custom mirrors from a config file.** `~/.config/netswitch/mirrors` (or a flag) so a user can
      add a mirror without editing the script — the arrays are the current answer and it costs a
      merge on every machine. `L`
- [ ] **Handle apt keys / `signed-by`.** Mirrors that need their own keyring (most non-Ubuntu PPAs and
      some Iranian mirrors) are not expressible today; the script writes plain `deb` lines. `L`

## Parked on purpose

- Nothing is parked.

## Environment traps

- Ubuntu ≥24.04 with `ubuntu.sources` present → `status` shows `apt: (empty)` and switching has no
  effect → write the deb822 file (item above).
- Stale apt index after switching → `Hash Sum mismatch` during install → `sudo apt-get update`.
- `systemctl restart docker` while a build runs → the build fails, containers stop → switch when idle.
- A log line on stdout inside `fastest_mirror` → a URL with timing text in it → nothing works, the
  source file is invalid; keep logs on stderr.
