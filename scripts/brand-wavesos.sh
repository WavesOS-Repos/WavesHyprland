#!/usr/bin/env bash
# Apply WavesOS branding (Arch-based). Safe to re-run.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

BRAND="$ROOT/assets/branding"

need_sudo() {
  if [[ "$(id -u)" -ne 0 ]]; then
    sudo "$@"
  else
    "$@"
  fi
}

[[ -d "$BRAND" ]] || {
  warn "No assets/branding/ — skip WavesOS branding"
  exit 0
}

log "Applying WavesOS branding…"

# --- os-release ---
if [[ -f "$BRAND/os-release" ]]; then
  need_sudo cp -a /etc/os-release "/etc/os-release.backup-pre-wavesos" 2>/dev/null || true
  need_sudo cp -a "$BRAND/os-release" /etc/os-release
  ok "Installed /etc/os-release (WavesOS)"
else
  warn "Missing assets/branding/os-release"
fi

# --- lsb-release (optional) ---
if [[ -f "$BRAND/lsb-release" ]]; then
  need_sudo cp -a "$BRAND/lsb-release" /etc/lsb-release
  ok "Installed /etc/lsb-release"
fi

# --- issue / motd ---
if [[ -f "$BRAND/issue" ]]; then
  need_sudo cp -a "$BRAND/issue" /etc/issue
  ok "Installed /etc/issue"
fi
if [[ -f "$BRAND/motd" ]]; then
  need_sudo cp -a "$BRAND/motd" /etc/motd
  ok "Installed /etc/motd"
fi

# --- GRUB distributor (if GRUB present) ---
if [[ -f /etc/default/grub ]] && [[ -f "$BRAND/grub-distributor" ]]; then
  dist="$(tr -d '\n' <"$BRAND/grub-distributor")"
  if grep -q '^GRUB_DISTRIBUTOR=' /etc/default/grub; then
    need_sudo sed -i "s/^GRUB_DISTRIBUTOR=.*/GRUB_DISTRIBUTOR=\"${dist}\"/" /etc/default/grub
  else
    echo "GRUB_DISTRIBUTOR=\"${dist}\"" | need_sudo tee -a /etc/default/grub >/dev/null
  fi
  if command -v grub-mkconfig >/dev/null 2>&1; then
    need_sudo grub-mkconfig -o /boot/grub/grub.cfg >/dev/null 2>&1 \
      && ok "GRUB distributor → ${dist}" \
      || warn "grub-mkconfig failed (branding file still set)"
  else
    ok "GRUB_DISTRIBUTOR set (run grub-mkconfig when ready)"
  fi
fi

# --- User-facing logo for fastfetch / apps ---
LOGO_DIR="${LOCAL_SHARE}/wavesos"
mkdir -p "$LOGO_DIR"
if [[ -f "$BRAND/logo.png" ]]; then
  cp -a "$BRAND/logo.png" "$LOGO_DIR/logo.png"
  ok "User logo → $LOGO_DIR/logo.png"
fi
if [[ -f "$BRAND/logo-ascii.txt" ]]; then
  cp -a "$BRAND/logo-ascii.txt" "$LOGO_DIR/logo-ascii.txt"
fi

# Deploy fastfetch config if shipped
if [[ -d "$ROOT/configs/fastfetch" ]]; then
  mkdir -p "${CONFIG_DIR}/fastfetch"
  cp -a "$ROOT/configs/fastfetch/." "${CONFIG_DIR}/fastfetch/" 2>/dev/null || true
  ok "fastfetch config deployed"
fi

if [[ -n "${SUDO_USER:-}" ]]; then
  chown -R "${SUDO_USER}:${SUDO_USER}" "$LOGO_DIR" "${CONFIG_DIR}/fastfetch" 2>/dev/null || true
fi

ok "WavesOS branding applied (Arch-based: ID_LIKE=arch)"
