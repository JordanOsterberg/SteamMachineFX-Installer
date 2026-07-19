#!/usr/bin/env bash

set -Eeuo pipefail

SERVICE_NAME="steam-machine-fx-broker"
SERVICE_FILE="${SERVICE_NAME}.service"

INSTALL_USER="deck"
INSTALL_GROUP="deck"
INSTALL_DIR="/home/${INSTALL_USER}/steam-machine-fx-broker"
SYSTEMD_DIR="/etc/systemd/system"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="${SCRIPT_DIR}/broker"
SOURCE_SERVICE="${SCRIPT_DIR}/${SERVICE_FILE}"

if [[ $EUID -ne 0 ]]; then
    echo "This installer requires root privileges."
    echo "Run it with:"
    echo "  sudo $0"
    exit 1
fi

if ! id "$INSTALL_USER" >/dev/null 2>&1; then
    echo "User '$INSTALL_USER' does not exist." >&2
    exit 1
fi

if [[ ! -d "$SOURCE_DIR" ]]; then
    echo "Broker source directory not found: $SOURCE_DIR" >&2
    exit 1
fi

if [[ ! -f "$SOURCE_SERVICE" ]]; then
    echo "Service file not found: $SOURCE_SERVICE" >&2
    exit 1
fi

if [[ ! -f "${SOURCE_DIR}/monitor.sh" ]]; then
    echo "monitor.sh not found in: $SOURCE_DIR" >&2
    exit 1
fi

echo "Stopping existing service, if installed..."
systemctl stop "$SERVICE_NAME.service" 2>/dev/null || true

echo "Installing broker files to $INSTALL_DIR..."
install -d \
    -o "$INSTALL_USER" \
    -g "$INSTALL_GROUP" \
    -m 0755 \
    "$INSTALL_DIR"

cp -a "${SOURCE_DIR}/." "$INSTALL_DIR/"

chown -R "$INSTALL_USER:$INSTALL_GROUP" "$INSTALL_DIR"
chmod 0755 "${INSTALL_DIR}/monitor.sh"

echo "Installing systemd service..."
install \
    -o root \
    -g root \
    -m 0644 \
    "$SOURCE_SERVICE" \
    "${SYSTEMD_DIR}/${SERVICE_FILE}"

echo "Reloading systemd..."
systemctl daemon-reload

echo "Enabling and starting service..."
systemctl enable --now "$SERVICE_NAME.service"

echo
echo "Installation complete."
echo
systemctl --no-pager --full status "$SERVICE_NAME.service" || true
