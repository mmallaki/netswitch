# netswitch — switch apt and Docker mirrors between Iran and the rest of the world

[فارسی](README.fa.md) · **English**

One 185-line bash script, run as root, that rewrites `/etc/apt/sources.list` and the
`registry-mirrors` entry of `/etc/docker/daemon.json` in one step. `ir` picks the fastest Iranian apt
and Docker mirror by connect time, `global` puts back `archive.ubuntu.com` and Docker Hub, `status`
prints what is configured right now. It exists because switching a laptop or a VPS between Iranian
mirrors (fast, but only inside the country) and global repos (slow or blocked inside) by hand meant
four edits in two formats, one of them written from memory every time.

## At a glance

| | |
|---|---|
| What | writes the apt source list and the Docker registry mirrors, then restarts Docker if it is running |
| Runs on | any Debian/Ubuntu host with `bash`, `curl`, `bc`, `python3`, `lsb_release`; root needed for `ir`/`global` |
| Status | single commit `a6af0ea` (2026-05-18), no version tag; `status` verified 2026-11-27 on Ubuntu 24.04.5 |
| Owner / visibility | mmallaki / public — `github.com/mmallaki/netswitch`, branch `master` |

## How it fits together

```mermaid
flowchart TD
    user["sudo netswitch ir|global|status"] --> case{which verb}
    case -->|ir| probe["curl time_connect to 2 apt + 2 Docker mirrors"]
    probe --> pick["fastest first, the rest kept as fallback"]
    pick --> aptfile["/etc/apt/sources.list"]
    pick --> daemon["/etc/docker/daemon.json — registry-mirrors"]
    case -->|global| gapt["archive.ubuntu.com → sources.list"]
    case -->|global| gdocker["delete registry-mirrors"]
    case -->|status| read["print first apt line + current mirrors"]
    gapt --> aptfile
    gdocker --> daemon
    aptfile --> done["printed summary"]
    daemon --> reload{"docker active?"}
    reload -->|yes| restart["systemctl restart docker"]
    reload -->|no| saved["changes saved, service untouched"]
```

## Repository map

| path | role |
|---|---|
| `netswitch.sh` | the whole tool: mirror lists, `fastest_mirror`, `apt_set`, `docker_set_mirrors`, `show_status`, the `case` |
| `README.md`, `README.fa.md` | this page and its Persian twin |
| `AGENTS.md` | file map and hard rules for an agent |
| `HANDOFF.md` | where the work stopped |
| `docs/` | open items, decisions with rejected options, architecture |

No build, no test suite, and nothing in CI that touches a system: the script edits files under
`/etc`, which no container can verify for you.

## Run it

```bash
# once
git clone https://github.com/mmallaki/netswitch.git ~/projects/netswitch
sudo cp ~/projects/netswitch/netswitch.sh /usr/local/bin/netswitch
sudo chmod +x /usr/local/bin/netswitch

# daily use
sudo netswitch ir       # Iranian mirrors; fastest apt and Docker mirror chosen by connect time
sudo netswitch global   # archive.ubuntu.com + Docker Hub
netswitch status        # read-only, no sudo needed
```

What `ir` writes:

| file | content |
|---|---|
| `/etc/apt/sources.list` | 4 `deb` lines for `$CODENAME` — `main restricted universe multiverse`, `-updates`, `-backports`, `-security` |
| `/etc/docker/daemon.json` | `registry-mirrors: [fastest, other]`, created if missing, other keys preserved |
| `/etc/apt/sources.list.bak` | the original list, copied once, the first time the script runs |

Known mirrors: apt `mirror.arvancloud.ir/ubuntu`, `repo.iut.ac.ir/repo/ubuntu`; Docker
`docker.arvancloud.ir`, `registry.docker.ir`; global apt `archive.ubuntu.com/ubuntu`.

## Verify it

| check | expected | seen |
|---|---|---|
| `bash -n netswitch.sh` | no output | no output (syntax clean) |
| `./netswitch.sh` with no argument | usage text, exit 1 | usage text, exit 1 |
| `./netswitch.sh status` | apt section + Docker section | `apt: (empty)`, `Docker: default (Docker Hub)` on this host |
| `grep -c '^deb ' /etc/apt/sources.list` | 4 after `ir`, 4 after `global` | not run in this pass — see below |
| `docker info \| grep -A3 'Registry Mirrors'` | the mirror list after `ir` | no line at all here (no mirrors set) |

`ir` and `global` were deliberately not executed during this documentation pass: they rewrite system
configuration and restart Docker. Run them on the machine that needs switching, then check the last
two rows.

Two readings worth knowing:

- `status` on this host prints `apt: (empty)` while apt itself still has Ubuntu packages. That is not
  a bug in the script's output: Ubuntu 24.04 keeps its sources in `/etc/apt/sources.list.d/ubuntu.sources`
  (deb822) and leaves `sources.list` as a one-line comment — 70 bytes here, saying the sources moved.
- `fastest_mirror` prints every probe to stderr and only the winning URL to stdout, which is why the
  `ir` run shows timings while `$(...)` receives exactly one URL.

## Decisions that are easy to get wrong

- **The apt switch is a no-op on Ubuntu 24.04+.** apt reads `ubuntu.sources` (deb822) and ignores
  `sources.list` while that file exists; the script writes `sources.list` only. On 24.04 you must also
  write the deb822 file (see `docs/OPEN-ITEMS.md`), otherwise the command prints success and changes
  nothing.
- **No `apt-get update` is run.** The indexes on disk still belong to the old mirror; the first
  `apt-get update` after switching is what makes the change effective, and a stale index shows up as
  `Hash Sum mismatch`.
- **The backup is made once, forever.** `sources.list.bak` is the file from the very first run; a
  later switch does not overwrite it, so "restore" means "return to the original", not "undo".
- **`global` deletes `registry-mirrors` rather than pointing it at Docker Hub.** Docker Hub has no
  mirror entry for the official registry; an empty list is the only correct "global" value.
- **Docker is restarted, not reloaded.** `systemctl restart docker` stops the daemon, so every
  container on it stops too (without `live-restore`); containers with a restart policy come back,
  one-off `docker run` containers do not, and in-flight pulls or builds fail. Switch when nothing is
  building.
- **Root for `ir`/`global`, never for `status`.** `status` only reads, so it is the safe first command
  on an unfamiliar host.

## Status and next

Current state: `HANDOFF.md`. Open work: `docs/OPEN-ITEMS.md` (cheapest first — deb822 support is the
one that matters on 24.04). Why it is one script and not a service: `docs/ARCHITECTURE.md`.

## Where to start reading

1. `AGENTS.md` — file map and hard rules
2. `HANDOFF.md` — where the work stopped
3. `docs/OPEN-ITEMS.md` — what is next
