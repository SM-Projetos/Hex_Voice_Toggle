// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasmoid

KCM.SimpleKCM {
    id: page

    property alias cfg_buttonSize: sizeSlider.value

    Kirigami.FormLayout {
        anchors.left: parent.left
        anchors.right: parent.right

        RowLayout {
            Kirigami.FormData.label: i18n("Tamanho do botão:")

            Slider {
                id: sizeSlider
                Layout.preferredWidth: Kirigami.Units.gridUnit * 16
                from: 24
                to: 64
                stepSize: 2
                snapMode: Slider.SnapAlways
                value: {
                    const configured = Number(Plasmoid.configuration.buttonSize);
                    if (!Number.isFinite(configured)) {
                        return 48;
                    }
                    return Math.max(24, Math.min(64, Math.round(configured / 2) * 2));
                }
            }

            Label {
                text: Math.round(sizeSlider.value) + " px"
                horizontalAlignment: Text.AlignRight
                Layout.minimumWidth: Math.round(Kirigami.Units.gridUnit * 2.5)
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Pré-visualização:")

            Item {
                implicitWidth: 64
                implicitHeight: 64

                Rectangle {
                    anchors.centerIn: parent
                    width: sizeSlider.value
                    height: width
                    radius: width / 2
                    color: "#27ae60"

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: Math.round(sizeSlider.value * 0.56)
                        height: width
                        source: "audio-input-microphone-symbolic"
                        isMask: true
                        color: "#ffffff"
                    }
                }
            }
        }

        Label {
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            text: i18n("O botão é um círculo preenchido com a cor do estado real do Hex (verde, vermelho ou cinza) e o microfone branco no centro.")
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.75
        }
    }
}
