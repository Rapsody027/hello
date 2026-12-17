#!/usr/bin/env bash
#
# rickroll.sh — Deploy a Rickroll HID payload via p4wnctl.py (P4wnP1-O2)
#
# This script:
#   1. Puts the P4wnP1-O2 gadget into HID mode (keyboard)
#   2. Runs the rickroll.py HID payload which opens the Windows Run dialog
#      and navigates to Rick Astley - "Never Gonna Give You Up"
#
# Requirements:
#   - Running as root (sudo)
#   - P4wnP1-O2 installed at /opt/p4wnp1 (or set P4WN_HOME)
#   - USB device controller enabled (dwc2, dr_mode=peripheral)
#
# Usage:
#   sudo ./rickroll.sh                 # run once
#   sudo ./rickroll.sh --loop          # re-run the payload continuously
#   P4WN_HOME=/opt/p4wnp1 sudo ./rickroll.sh
#
# Target: Windows host (opens default browser to the Rickroll URL)

set -euo pipefail

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
P4WN_HOME="${P4WN_HOME:-/opt/p4wnp1}"
P4WN_CTL="${P4WN_HOME}/p4wnctl.py"
HID_MODE="${HID_MODE:-hid}"               # "hid" or "hid_net" (hid_net also gives network)
RICKROLL_URL="${P4WN_RICKROLL_URL:-https://www.youtube.com/watch?v=dQw4w9WgXcQ}"
LOOP="${1:-}"

if [[ ! -x "$P4WN_CTL" && ! -f "$P4WN_CTL" ]]; then
    echo "[!] p4wnctl.py not found at $P4WN_CTL" >&2
    echo "    Set P4WN_HOME to your P4wnP1-O2 installation directory." >&2
    exit 1
fi

if [[ "$EUID" -ne 0 ]]; then
    echo "[!] This script must be run as root (sudo)." >&2
    exit 1
fi

echo "[*] P4wnP1-O2 Rickroll for Windows"
echo "[*] P4WN_HOME : $P4WN_HOME"
echo "[*] HID mode  : $HID_MODE"
echo "[*] Rickroll  : $RICKROLL_URL"
echo ""

# ---------------------------------------------------------------------------
# Step 1: Preflight — ensure USB gadget subsystem is ready
# ---------------------------------------------------------------------------
echo "[*] Running USB preflight…"
python3 "$P4WN_CTL" usb prep || true

# ---------------------------------------------------------------------------
# Step 2: Apply HID mode
# ---------------------------------------------------------------------------
echo "[*] Setting USB mode to $HID_MODE…"
python3 "$P4WN_CTL" usb set "$HID_MODE"

# Give the gadget a moment to re-enumerate
sleep 2

# ---------------------------------------------------------------------------
# Step 3: Run the rickroll HID payload
# ---------------------------------------------------------------------------
PAYLOAD="${P4WN_HOME}/payloads/hid/rickroll.py"

if [[ ! -f "$PAYLOAD" ]]; then
    echo "[!] Rickroll payload not found at $PAYLOAD" >&2
    echo "    Create payloads/hid/rickroll.py first." >&2
    exit 1
fi

run_rickroll() {
    echo "[*] Executing rickroll HID payload…"
    P4WN_RICKROLL_URL="$RICKROLL_URL" python3 "$PAYLOAD"
    local rc=$?
    if [[ $rc -eq 0 ]]; then
        echo "[+] Rickroll payload completed successfully."
    else
        echo "[!] Rickroll payload exited with code $rc." >&2
    fi
    return $rc
}

if [[ "$LOOP" == "--loop" || "$LOOP" == "-l" ]]; then
    echo "[*] Loop mode enabled — press Ctrl+C to stop."
    while true; do
        run_rickroll || true
        echo "[*] Waiting 10 seconds before next run…"
        sleep 10
    done
else
    run_rickroll
fi

echo "[*] Done."