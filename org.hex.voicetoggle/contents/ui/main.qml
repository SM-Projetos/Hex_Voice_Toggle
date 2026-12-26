// SPDX-License-Identifier: GPL-3.0-or-later
//
// Hex Voice Toggle — botão compacto de ditado para o Hex.
// Plasma 6 (QML) / Wayland. O único estado visual é derivado de
// `hex status --json`; o acionamento usa sempre `hex dictation toggle --json`.

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    // ---- Temporização (ms) -------------------------------------------------
    readonly property int idlePollInterval: 2000
    readonly property int activePollInterval: 500
    readonly property int unavailablePollInterval: 3000
    readonly property int confirmPollInterval: 200
    readonly property int confirmWindow: 3000
    readonly property int statusTimeout: 4000
    readonly property int toggleTimeout: 5000

    // ---- Cores da paleta Breeze --------------------------------------------
    readonly property color greenColor: "#27ae60"
    readonly property color redColor: "#da4453"
    readonly property color grayColor: "#7f8c8d"

    // ---- Estado real, preenchido apenas por `hex status --json` -------------
    property bool hasStatus: false
    property string captureState: "unknown"
    property bool listenerRunning: false
    property string listenerStatus: ""
    property string statusError: "consultando o Hex…"

    // ---- Controle de processos em andamento --------------------------------
    property bool statusInFlight: false
    property bool statusPollQueued: false
    property bool toggleInFlight: false
    property string inflightStatusCommand: ""
    property string inflightToggleCommand: ""
    property string toggleError: ""
    property double fastPollDeadline: 0
    property string stateBeforeAction: ""

    // ---- Configuração ------------------------------------------------------
    readonly property string hexBinary: {
        const configured = Plasmoid.configuration.hexBinary;
        return (typeof configured === "string" && configured.trim().length > 0)
            ? configured.trim()
            : "hex";
    }
    readonly property string hexExecutable: shellQuote(hexBinary)
    readonly property string statusCommand: hexExecutable + " status --json"
    readonly property string toggleCommand: hexExecutable + " dictation toggle --json"

    readonly property int buttonSize: {
        const configured = Number(Plasmoid.configuration.buttonSize);
        if (!Number.isFinite(configured)) {
            return 48;
        }
        return Math.max(24, Math.min(64, Math.round(configured)));
    }
    readonly property int iconSize: Math.max(14, Math.round(buttonSize * 0.56))

    // Verde: listener ativo e captura ociosa.
    // Vermelho: Hex gravando ou transcrevendo.
    // Cinza: qualquer outra situação (inclusive falha ou estado desconhecido).
    readonly property string visualState: {
        if (!hasStatus) {
            return "gray";
        }
        if (captureState === "recording" || captureState === "transcribing") {
            return "red";
        }
        if (captureState === "idle" && listenerRunning) {
            return "green";
        }
        return "gray";
    }
    readonly property color stateColor: visualState === "green" ? greenColor
        : visualState === "red" ? redColor
        : grayColor

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.onActivated: root.toggleDictation()

    toolTipTextFormat: Text.PlainText
    toolTipMainText: "Hex Voice Toggle"
    toolTipSubText: root.tooltipBody()

    Layout.minimumWidth: buttonSize
    Layout.preferredWidth: buttonSize
    Layout.maximumWidth: buttonSize
    Layout.minimumHeight: buttonSize
    Layout.preferredHeight: buttonSize
    Layout.maximumHeight: buttonSize

    // ---- Processos ---------------------------------------------------------
    Plasma5Support.DataSource {
        id: statusSource
        engine: "executable"
        connectedSources: []

        onNewData: function(source, data) {
            if (!root.statusInFlight || source !== root.inflightStatusCommand) {
                return;
            }
            root.handleStatusResult(data);
        }
    }

    Plasma5Support.DataSource {
        id: toggleSource
        engine: "executable"
        connectedSources: []

        onNewData: function(source, data) {
            if (!root.toggleInFlight || source !== root.inflightToggleCommand) {
                return;
            }
            root.handleToggleResult(data);
        }
    }

    Timer {
        id: pollTimer
        repeat: false
        onTriggered: root.requestStatusPoll()
    }

    Timer {
        id: statusWatchdog
        interval: root.statusTimeout
        repeat: false
        onTriggered: root.handleStatusTimeout()
    }

    Timer {
        id: toggleWatchdog
        interval: root.toggleTimeout
        repeat: false
        onTriggered: root.handleToggleTimeout()
    }

    Component.onCompleted: root.requestStatusPoll()

    // ---- Utilidades --------------------------------------------------------
    function shellQuote(value) {
        if (/^[A-Za-z0-9_@%+=:,./-]+$/.test(value)) {
            return value;
        }
        return "'" + value.replace(/'/g, "'\\''") + "'";
    }

    function parseReply(stdout) {
        if (typeof stdout !== "string" || stdout.trim().length === 0) {
            return null;
        }
        try {
            const parsed = JSON.parse(stdout);
            if (parsed !== null && typeof parsed === "object" && !Array.isArray(parsed)) {
                return parsed;
            }
        } catch (error) {
            return null;
        }
        return null;
    }

    function firstLine(text) {
        const line = String(text || "").trim().split("\n")[0] || "";
        return line.length > 160 ? line.slice(0, 157) + "…" : line;
    }

    function exitCodeOf(data) {
        const code = Number(data["exit code"]);
        return Number.isFinite(code) ? code : -1;
    }

    function describeCliFailure(exitCode, stdout, stderr) {
        if (exitCode === 3) {
            return "Hex não está em execução";
        }
        if (exitCode === 127) {
            return "CLI do Hex não encontrada";
        }
        const reply = parseReply(stdout);
        if (reply && typeof reply.code === "string") {
            let text = reply.code;
            if (typeof reply.message === "string" && reply.message.trim().length > 0) {
                text += ": " + firstLine(reply.message);
            }
            return text;
        }
        const detail = firstLine(stderr);
        if (detail.length > 0) {
            return detail;
        }
        return exitCode >= 0 ? "código de saída " + exitCode : "processo sem código de saída";
    }

    // ---- Consulta de estado ------------------------------------------------
    function nextPollDelay() {
        if (Date.now() < fastPollDeadline) {
            return confirmPollInterval;
        }
        if (visualState === "red") {
            return activePollInterval;
        }
        if (visualState === "green") {
            return idlePollInterval;
        }
        return unavailablePollInterval;
    }

    function scheduleNextPoll(immediate) {
        pollTimer.stop();
        pollTimer.interval = immediate ? 0 : nextPollDelay();
        pollTimer.start();
    }

    function requestStatusPoll() {
        pollTimer.stop();
        if (statusInFlight) {
            statusPollQueued = true;
            return;
        }
        statusPollQueued = false;
        const command = statusCommand;
        inflightStatusCommand = command;
        statusInFlight = true;
        statusWatchdog.restart();
        statusSource.connectSource(command);
    }

    function setStatusUnavailable(reason) {
        hasStatus = false;
        captureState = "unknown";
        listenerRunning = false;
        listenerStatus = "";
        statusError = reason;
    }

    function applyStatus(reply) {
        if (reply.status !== "status"
                || !reply.capture || typeof reply.capture !== "object"
                || typeof reply.capture.state !== "string"
                || !reply.listener || typeof reply.listener !== "object"
                || typeof reply.listener.running !== "boolean") {
            setStatusUnavailable("resposta inválida de hex status");
            return;
        }

        hasStatus = true;
        captureState = reply.capture.state;
        listenerRunning = reply.listener.running;
        listenerStatus = typeof reply.listener.status === "string" ? reply.listener.status : "";

        if (captureState === "recording" || captureState === "transcribing") {
            statusError = "";
        } else if (captureState === "idle") {
            statusError = listenerRunning
                ? ""
                : "listener do Hex parado" + (listenerStatus.length > 0 ? " (" + listenerStatus + ")" : "");
        } else {
            statusError = "estado de captura desconhecido (" + captureState + ")";
        }
    }

    function finishStatusPoll() {
        // Enquanto a mudança gerada por um toggle ainda não aparece, consulta
        // rapidamente; assim que o estado real muda, volta ao ritmo normal.
        if (fastPollDeadline > 0 && hasStatus) {
            if (stateBeforeAction.length === 0) {
                if (captureState === "recording" || captureState === "transcribing") {
                    fastPollDeadline = 0;
                } else {
                    stateBeforeAction = captureState;
                }
            } else if (captureState !== stateBeforeAction) {
                fastPollDeadline = 0;
            }
        }
        scheduleNextPoll(statusPollQueued);
    }

    function handleStatusResult(data) {
        statusInFlight = false;
        statusWatchdog.stop();
        const command = inflightStatusCommand;
        inflightStatusCommand = "";
        if (command.length > 0) {
            statusSource.disconnectSource(command);
        }

        const exitCode = exitCodeOf(data);
        const stdout = String(data["stdout"] || "");
        const stderr = String(data["stderr"] || "");

        if (exitCode !== 0) {
            setStatusUnavailable("hex status falhou (código " + exitCode + "): "
                + describeCliFailure(exitCode, stdout, stderr));
        } else {
            const reply = parseReply(stdout);
            if (reply) {
                applyStatus(reply);
            } else {
                setStatusUnavailable("resposta inválida de hex status");
            }
        }
        finishStatusPoll();
    }

    function handleStatusTimeout() {
        if (!statusInFlight) {
            return;
        }
        statusInFlight = false;
        const command = inflightStatusCommand;
        inflightStatusCommand = "";
        if (command.length > 0) {
            statusSource.disconnectSource(command);
        }
        setStatusUnavailable("tempo esgotado ao consultar hex status");
        finishStatusPoll();
    }

    // ---- Acionamento (botão e atalho global usam este mesmo caminho) --------
    function toggleDictation() {
        if (toggleInFlight) {
            return;
        }
        toggleInFlight = true;
        toggleError = "";
        const command = toggleCommand;
        inflightToggleCommand = command;
        toggleWatchdog.restart();
        toggleSource.connectSource(command);
    }

    function handleToggleResult(data) {
        toggleInFlight = false;
        toggleWatchdog.stop();
        const command = inflightToggleCommand;
        inflightToggleCommand = "";
        if (command.length > 0) {
            toggleSource.disconnectSource(command);
        }

        const exitCode = exitCodeOf(data);
        const stdout = String(data["stdout"] || "");
        const stderr = String(data["stderr"] || "");
        const reply = parseReply(stdout);

        if (exitCode === 0 && reply && reply.status === "done") {
            // A CLI aceitou o toggle; o estado real é confirmado já e, se o
            // listener demorar a refletir, em intervalos curtos.
            stateBeforeAction = hasStatus ? captureState : "";
            fastPollDeadline = Date.now() + confirmWindow;
            requestStatusPoll();
        } else if (exitCode === 0) {
            toggleError = "resposta inválida de hex dictation toggle";
            requestStatusPoll();
        } else {
            toggleError = "hex dictation toggle falhou (código " + exitCode + "): "
                + describeCliFailure(exitCode, stdout, stderr);
            requestStatusPoll();
        }
    }

    function handleToggleTimeout() {
        if (!toggleInFlight) {
            return;
        }
        toggleInFlight = false;
        const command = inflightToggleCommand;
        inflightToggleCommand = "";
        if (command.length > 0) {
            toggleSource.disconnectSource(command);
        }
        toggleError = "tempo esgotado ao executar hex dictation toggle";
        requestStatusPoll();
    }

    // ---- Texto de apoio (somente tooltip ao passar o mouse) -----------------
    function shortcutLabel() {
        const sequence = Plasmoid.globalShortcut;
        if (!sequence) {
            return "";
        }
        const text = String(sequence);
        return text === "undefined" ? "" : text;
    }

    function tooltipBody() {
        let text;
        if (visualState === "green") {
            text = "Pronto — Hex inativo";
        } else if (visualState === "red") {
            text = captureState === "recording"
                ? "Gravando — clique para encerrar"
                : "Transcrevendo…";
        } else {
            text = "Indisponível — " + (statusError.length > 0 ? statusError : "estado desconhecido");
        }
        if (toggleInFlight) {
            text += "\nexecutando toggle…";
        }
        if (toggleError.length > 0) {
            text += "\nÚltimo toggle: " + toggleError;
        }
        const shortcut = shortcutLabel();
        if (shortcut.length > 0) {
            text += "\nAtalho global: " + shortcut;
        }
        return text;
    }

    // ---- Interface: somente o botão de microfone ----------------------------
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        activeFocusOnTab: true
        acceptedButtons: Qt.LeftButton

        onClicked: Plasmoid.activated()

        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Space:
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Select:
                Plasmoid.activated();
                event.accepted = true;
                break;
            }
        }

        Accessible.role: Accessible.Button
        Accessible.name: "Hex Voice Toggle"
        Accessible.description: root.tooltipBody()
        Accessible.onPressAction: Plasmoid.activated()

        Rectangle {
            id: circle
            anchors.centerIn: parent
            width: root.buttonSize
            height: root.buttonSize
            radius: width / 2
            color: root.stateColor
            border.width: mouseArea.activeFocus ? 2 : 0
            border.color: Kirigami.Theme.focusColor
            opacity: mouseArea.pressed ? 0.82 : 1.0

            Kirigami.Icon {
                anchors.centerIn: parent
                width: root.iconSize
                height: root.iconSize
                source: "audio-input-microphone-symbolic"
                isMask: true
                color: "#ffffff"
                active: mouseArea.containsMouse || mouseArea.pressed
            }
        }
    }
}
