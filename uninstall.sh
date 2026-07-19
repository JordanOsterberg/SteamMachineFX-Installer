#!/usr/bin/env bash

set -Eeuo pipefail

SERVICE_NAME="steam-machine-fx-broker"
INSTALL_DIR="/home/deck/steam-machine-fx-broker"
SERVICE_PATH="/etc/systemd/system/${SERVICE_NAME}.service"

if [[ $EUID -ne 0 ]]; then
    echo "This uninstaller requires root privileges."
    echo "Run it with:"
    echo "  sudo $0"
    exit 1
fi

echo "Stopping and disabling service..."
systemctl disable --now "$SERVICE_NAME.service" 2>/dev/null || true

echo "Removing systemd service..."
rm -f "$SERVICE_PATH"

systemctl daemon-reload
systemctl reset-failed "$SERVICE_NAME.service" 2>/dev/null || true

echo "Removing installed broker files..."
rm -rf "$INSTALL_DIR"

echo "Uninstallation complete."
