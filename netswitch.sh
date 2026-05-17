#!/bin/bash
# ============================================================
#  netswitch.sh — سوئیچ میرور apt و Docker
#  استفاده:
#    sudo ./netswitch.sh ir        # حالت ایران
#    sudo ./netswitch.sh global    # حالت اینترنت جهانی
#    sudo ./netswitch.sh status    # وضعیت فعلی
# ============================================================

set -euo pipefail

CODENAME=$(lsb_release -cs)

# ── میرورهای ایران ──
APT_IR_MIRRORS=(
    "http://mirror.arvancloud.ir/ubuntu"
    "http://repo.iut.ac.ir/repo/ubuntu"
)
DOCKER_IR_MIRRORS=(
    "https://docker.arvancloud.ir"
    "https://registry.docker.ir"
)

# ── میرورهای جهانی ──
APT_GLOBAL="http://archive.ubuntu.com/ubuntu"

# ────────────────────────────────────────────────────────────
GREEN='\033[0;32m'; CYAN='\033[0;36m'; YELLOW='\033[1;33m'; NC='\033[0m'
ok()      { echo -e "${GREEN}✓${NC} $*"; }
info()    { echo -e "${YELLOW}→${NC} $*"; }
section() { echo -e "\n${CYAN}── $* ──${NC}"; }

require_root() {
    [[ $EUID -eq 0 ]] || { echo "Error: run with sudo."; exit 1; }
}

# ────────────────────────────────────────────────────────────
# سریع‌ترین میرور رو پیدا کن
# پرینت‌ها به stderr می‌رن، فقط نتیجه نهایی به stdout
# ────────────────────────────────────────────────────────────
fastest_mirror() {
    local mirrors=("$@")
    local best_url="" best_time=9999

    info "Checking mirror speeds..." >&2
    for url in "${mirrors[@]}"; do
        local t
        t=$(curl -o /dev/null -s -w "%{time_connect}" --connect-timeout 3 "$url" 2>/dev/null || echo "9999")
        echo "  $(printf '%.3f' "$t")s  $url" >&2
        if (( $(echo "$t < $best_time" | bc -l) )); then
            best_time="$t"
            best_url="$url"
        fi
    done

    # فقط این خط به stdout می‌ره و توسط $() گرفته می‌شه
    echo "$best_url"
}

# ────────────────────────────────────────────────────────────
# apt
# ────────────────────────────────────────────────────────────
APT_SOURCES="/etc/apt/sources.list"

apt_set() {
    local mirror="$1" label="$2"
    # بک‌آپ اول‌بار
    [[ -f "${APT_SOURCES}.bak" ]] || cp "$APT_SOURCES" "${APT_SOURCES}.bak"
    cat > "$APT_SOURCES" <<EOF
# netswitch — $label
deb $mirror $CODENAME main restricted universe multiverse
deb $mirror ${CODENAME}-updates main restricted universe multiverse
deb $mirror ${CODENAME}-backports main restricted universe multiverse
deb $mirror ${CODENAME}-security main restricted universe multiverse
EOF
    ok "apt → $mirror"
}

# ────────────────────────────────────────────────────────────
# Docker
# ────────────────────────────────────────────────────────────
DAEMON="/etc/docker/daemon.json"

docker_set_mirrors() {
    # آرایه bash رو به JSON تبدیل می‌کنه
    local mirrors=("$@")
    local json="["
    for m in "${mirrors[@]}"; do
        json+="\"$m\","
    done
    json="${json%,}]"  # کاما آخر رو حذف می‌کنه

    mkdir -p /etc/docker
    if [[ -f "$DAEMON" ]]; then
        python3 -c "
import json
d = json.load(open('$DAEMON'))
mirrors = json.loads('$json')
if mirrors: d['registry-mirrors'] = mirrors
else: d.pop('registry-mirrors', None)
json.dump(d, open('$DAEMON','w'), indent=2)
"
    else
        python3 -c "
import json
mirrors = json.loads('$json')
d = {'registry-mirrors': mirrors} if mirrors else {}
json.dump(d, open('$DAEMON','w'), indent=2)
"
    fi
}

docker_reload() {
    if systemctl is-active --quiet docker 2>/dev/null; then
        systemctl daemon-reload && systemctl restart docker
        ok "Docker restarted"
    else
        ok "Docker inactive — changes saved"
    fi
}

# ────────────────────────────────────────────────────────────
# وضعیت فعلی
# ────────────────────────────────────────────────────────────
show_status() {
    section "apt"
    grep "^deb " "$APT_SOURCES" 2>/dev/null | head -1 || echo "  (empty)"
    section "Docker"
    if [[ -f "$DAEMON" ]]; then
        python3 -c "
import json
d = json.load(open('$DAEMON'))
m = d.get('registry-mirrors')
print('  mirrors:', m if m else 'default (Docker Hub)')
"
    else
        echo "  mirrors: default (Docker Hub)"
    fi
}

# ────────────────────────────────────────────────────────────
# main
# ────────────────────────────────────────────────────────────
case "${1:-}" in
    ir|iran)
        require_root
        section "Iran mode"

        # سریع‌ترین میرور apt رو انتخاب می‌کنه
        best_apt=$(fastest_mirror "${APT_IR_MIRRORS[@]}")
        apt_set "$best_apt" "Iran"

        # داکر: سریع‌ترین اول، بقیه بعد
        best_docker=$(fastest_mirror "${DOCKER_IR_MIRRORS[@]}")
        ordered_docker=("$best_docker")
        for m in "${DOCKER_IR_MIRRORS[@]}"; do
            [[ "$m" != "$best_docker" ]] && ordered_docker+=("$m")
        done
        docker_set_mirrors "${ordered_docker[@]}"
        docker_reload

        ok "Switched to Iran mirrors"
        ;;
    global)
        require_root
        section "Global mode"
        apt_set "$APT_GLOBAL" "Global"
        docker_set_mirrors
        docker_reload
        ok "Switched to global repositories"
        ;;
    status)
        show_status
        ;;
    *)
        echo "
Usage: sudo $0 [ir|global|status]

  ir      Iran mirrors   (fastest selected automatically)
  global  Global repos   (ubuntu.com + Docker Hub)
  status  Show current config
"
        exit 1
        ;;
esac
