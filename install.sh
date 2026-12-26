#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Instala (ou atualiza) o widget Hex Voice Toggle no perfil do usuário.
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_ID="org.hex.voicetoggle"
PKG_DIR="$SRC_DIR/$PKG_ID"

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "erro: kpackagetool6 não encontrado (pacote plasma-workspace)" >&2
    exit 1
fi

DEST_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/$PKG_ID"
if [ -d "$DEST_DIR" ]; then
    kpackagetool6 --type Plasma/Applet --upgrade "$PKG_DIR"
    echo "Widget $PKG_ID atualizado."
else
    kpackagetool6 --type Plasma/Applet --install "$PKG_DIR"
    echo "Widget $PKG_ID instalado."
fi

if command -v kbuildsycoca6 >/dev/null 2>&1; then
    kbuildsycoca6 >/dev/null 2>&1 || true
fi
