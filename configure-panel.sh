#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Adiciona o Hex Voice Toggle ao primeiro painel do Plasma (se ainda não existir)
# e configura o atalho global padrão via API oficial de scripting do Plasma 6.
set -euo pipefail

PKG_ID="org.hex.voicetoggle"
SHORTCUT="${1:-Meta+Alt+H}"

if ! command -v qdbus6 >/dev/null 2>&1; then
    echo "erro: qdbus6 não encontrado (pacote qttools6-dev-tools ou similar)" >&2
    exit 1
fi

SCRIPT=$(cat <<EOF
var target = "$PKG_ID";
var shortcut = "$SHORTCUT";
var allPanels = panels();
if (allPanels.length === 0) {
    throw new Error("nenhum painel do Plasma encontrado");
}
var chosen = allPanels[0];
var found = null;
for (var p = 0; p < allPanels.length; p++) {
    var ws = allPanels[p].widgets();
    for (var i = 0; i < ws.length; i++) {
        if (ws[i].type === target) {
            chosen = allPanels[p];
            found = ws[i];
            break;
        }
    }
    if (found) {
        break;
    }
}
if (!found) {
    found = chosen.addWidget(target);
}
if (found.globalShortcut !== shortcut) {
    found.globalShortcut = shortcut;
}
print("widgetId=" + found.id + ";shortcut=" + found.globalShortcut);
EOF
)

qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$SCRIPT"
