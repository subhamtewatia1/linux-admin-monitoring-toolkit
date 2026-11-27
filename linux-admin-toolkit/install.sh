#!/usr/bin/env bash
# install.sh - make scripts executable and add a 'lat' command to PATH
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
chmod +x "$DIR"/admin-toolkit.sh "$DIR"/install.sh "$DIR"/tests/*.sh "$DIR"/modules/*.sh "$DIR"/lib/*.sh
mkdir -p "$DIR"/logs "$DIR"/reports "$DIR"/backups
# when run via sudo, keep the folders owned by the real user
[[ -n ${SUDO_USER:-} ]] && chown -R "$SUDO_USER": "$DIR"
if [[ $EUID -eq 0 ]]; then
    ln -sf "$DIR/admin-toolkit.sh" /usr/local/bin/lat
    echo "Installed: run 'lat' from anywhere."
else
    echo "Scripts made executable. Run with sudo to also install the 'lat' command."
fi
