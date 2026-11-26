# Architecture

<!-- Read only when the question is "why is it built this way". The README answers "what is it";
     HANDOFF answers "where are we". This file answers "why these pieces and not others". -->

## The problem this shape solves

Switching a host between Iranian and global mirrors was four manual edits — a `deb` line block and a
JSON key — done at the worst possible moment (a slow or blocked install), from memory, with no backup
and no way to see what was currently set. The failure repeats: the file looks right, `apt-get update`
still hits the old host, and the cause is a stale index or a mirror that no longer carries the
release. A 185-line script that measures the mirrors and writes both files in one step is the
smallest thing that removes the memory and the timing from the job.

## Layers

| layer | responsibility | what must never leak into it |
|---|---|---|
| argument dispatch (`case`) | the three verbs and the usage text | mirror URLs, file paths |
| probe (`fastest_mirror`) | time each candidate, emit one URL on stdout | file writes; log lines on stdout |
| writers (`apt_set`, `docker_set_mirrors`) | produce exactly one valid file format | mirror selection, retries |
| runtime hook (`docker_reload`) | restart the daemon only when it is active | JSON editing |
| readers (`show_status`) | print what is configured now, read-only, no root | any write |

## Flow

```mermaid
sequenceDiagram
    participant U as sudo netswitch ir
    participant S as netswitch.sh
    participant M as mirrors
    participant F as /etc/apt/sources.list
    participant D as /etc/docker/daemon.json
    participant Y as systemd
    U->>S: ir
    S->>S: require_root, lsb_release -cs
    S->>M: curl time_connect × 4 (3 s timeout, stderr)
    M-->>S: one winning URL per list
    S->>F: backup once, write 4 deb lines
    S->>D: mkdir -p, json edit registry-mirrors
    S->>Y: is-active docker → daemon-reload, restart
    S-->>U: ✓ lines
```

## State: files versus runtime

| state | owner | where |
|---|---|---|
| apt sources | root, distribution | `/etc/apt/sources.list` (written) and `/etc/apt/sources.list.d/ubuntu.sources` (read by apt, **not written**) |
| original apt sources | this script, once | `/etc/apt/sources.list.bak` |
| Docker registry mirrors | root, Docker daemon | `/etc/docker/daemon.json` → in memory after restart |
| mirror catalogue | this repo | `netswitch.sh` arrays |
| what is active right now | the files, not the script | `netswitch status` or `apt-cache policy` / `docker info` |

The script keeps no state of its own. That is deliberate — a switch made by hand is indistinguishable
from one made by the script, and `status` reports the files rather than a memory.

## Gates

- `bash -n netswitch.sh` — proves it parses; cannot prove a URL is right or that the file it writes is
  valid for the release.
- `./netswitch.sh status` — proves the read path and the file locations on this host; cannot prove the
  write path.
- `check-docs.py` — proves both READMEs and the switch link exist, no secrets; cannot prove the docs are
  true.
- No automated gate touches `/etc`. The honest statement is: the write path is verified by running it
  on a disposable host (`docs/OPEN-ITEMS.md`, test matrix).

## What was tried and dropped

- **Editing existing `sources.list` with `sed`** — dropped: leaves third-party lines pointing at a
  mirror that does not carry them; a full rewrite is predictable.
- **A fixed mirror preference** — dropped: correct on one ISP and wrong on the next; connect-time
  measurement replaced it.
- **`ping` for reachability** — dropped: ICMP is filtered often enough to measure the block.
- **`systemctl reload docker`** — dropped: `registry-mirrors` is read at daemon start, so a reload
  changes nothing while looking like success.
- **A config file / Ansible role** — dropped for one host; the arrays plus a single copyable file are
  the whole distribution story. Revisit when a second host needs a different mirror set.
