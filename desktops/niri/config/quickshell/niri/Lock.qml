import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Pam

// Session lock for niri, on the compositor's own ext-session-lock protocol.
//
// This is the hyprland shell's lock (modules/lock/Lock.qml) ported to the niri
// config. The lock itself was never Hyprland-specific — ext-session-lock and
// PAM are compositor-agnostic, and niri implements the protocol — so the port
// is not about the locking at all. It is about the surroundings: the niri
// config has no Theme/Pywal singletons, so the palette, the wallpaper and the
// UI font are resolved here instead of imported.
//
// The protocol is deliberately unforgiving: once locked, the session stays
// locked until *this process* unlocks it, and if the process dies the
// compositor keeps the screen blanked rather than letting anyone in. That is
// the security guarantee, and it means every failure path here has to end
// somewhere the user can still type — never in a disabled field. So PAM errors
// re-arm the prompt rather than latching, and the field is only ever disabled
// while a check is actually in flight.
Scope {
    id: root

    property string password: ""
    property bool busy: false
    property string status: ""
    property bool statusIsError: false
    property int attempts: 0

    readonly property bool locked: lock.locked

    function lock_() {
        if (lock.locked) return
        password = ""
        status = ""
        statusIsError = false
        attempts = 0
        lock.locked = true
    }

    function submit() {
        if (busy || password === "") return
        busy = true
        status = "Checking…"
        statusIsError = false
        if (!pam.start()) {
            // never leave the prompt dead: say so and let them try again
            busy = false
            status = "Could not start authentication"
            statusIsError = true
        }
    }

    function keyed(event) {
        if (busy) return
        switch (event.key) {
        case Qt.Key_Return:
        case Qt.Key_Enter:
            submit(); break
        case Qt.Key_Backspace:
            root.password = event.modifiers & Qt.ControlModifier
                          ? "" : root.password.slice(0, -1)
            break
        case Qt.Key_Escape:
            root.password = ""; break
        case Qt.Key_U:
            if (event.modifiers & Qt.ControlModifier) { root.password = ""; break }
            // fall through
        default:
            if (event.text && event.text.length === 1 && event.text >= " ")
                root.password += event.text
        }
        event.accepted = true
    }

    IpcHandler {
        target: "lock"
        function lock(): void { root.lock_() }
        function isLocked(): bool { return lock.locked }
        // A deliberate escape hatch. It does not weaken the lock: it protects
        // against someone at the keyboard, who cannot reach a shell to call
        // this without unlocking first. Anything already running as this user
        // is inside the fence regardless.
        function unlock(): void { lock.locked = false }
    }

    // ---------------------------------------------------------------- theme
    // The hyprland shell gets these from Theme.qml + services/Pywal.qml. The
    // niri config has neither, so the same tokens are derived here from the
    // same source of truth ($XDG_CACHE_HOME/wal/colors.json) and the same rules, to
    // keep the two locks looking identical.
    QtObject {
        id: t

        property bool ready: false
        property string wallpaper: ""
        property color walBg: "#1e1e2e"
        property var walColors: []

        // pure black ground, warm bone type — the shell's "ink and paper"
        readonly property color ink:  "#000000"
        readonly property color bone: "#e8e2d6"

        readonly property color base:    ink
        readonly property color island:  saturate(withLightness(walBg, 0.045), 2.4)
        readonly property color text:    bone
        readonly property color subtext: mix(text, base, 0.35)
        readonly property color overlay: mix(text, base, 0.60)

        readonly property color accent: pick(4, "#cba6f7")
        readonly property color red:    "#f38ba8"
        readonly property color border: alpha(mix(accent, bone, 0.35), 0.22)
        readonly property color selectionBorder: alpha(accent, 0.55)

        readonly property int radius: 14
        readonly property int borderWidth: 1
        readonly property int padding: 12
        readonly property int fontSize: 13
        readonly property int fontSizeLarge: 16
        readonly property int animFast: 140

        property string uiFont: "Cantarell"
        readonly property string fontFamily: "JetBrainsMono Nerd Font"

        function pick(i, fallback) {
            return ready && walColors.length > i ? walColors[i] : fallback
        }
        // Qt.darker(c, 1.0) is a no-op that coerces a string like "black" into
        // a real colour — without it the .r/.g/.b reads below yield NaN.
        function mix(a, b, k) {
            const ca = Qt.darker(a, 1.0)
            const cb = Qt.darker(b, 1.0)
            return Qt.rgba(ca.r + (cb.r - ca.r) * k,
                           ca.g + (cb.g - ca.g) * k,
                           ca.b + (cb.b - ca.b) * k, 1)
        }
        function alpha(c, a) {
            const cc = Qt.darker(c, 1.0)
            return Qt.rgba(cc.r, cc.g, cc.b, a)
        }
        function saturate(c, k) {
            const cc = Qt.darker(c, 1.0)
            const l = (Math.max(cc.r, cc.g, cc.b) + Math.min(cc.r, cc.g, cc.b)) / 2
            const ch = v => Math.max(0, Math.min(1, l + (v - l) * k))
            return Qt.rgba(ch(cc.r), ch(cc.g), ch(cc.b), 1)
        }
        function withLightness(c, l) {
            const cc = Qt.darker(c, 1.0)
            const cur = (Math.max(cc.r, cc.g, cc.b) + Math.min(cc.r, cc.g, cc.b)) / 2
            if (cur <= 0.001) return Qt.rgba(l, l, l, 1)
            return l > cur ? mix(cc, "white", (l - cur) / (1 - cur))
                           : mix(cc, "black", (cur - l) / cur)
        }
    }

    // retint the moment pywal rewrites the palette — no restart
    FileView {
        id: walFile
        path: Qt.resolvedUrl("file://" + Quickshell.env("XDG_CACHE_HOME") + "/wal/colors.json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const j = JSON.parse(walFile.text())
                const list = []
                for (let i = 0; i < 16; i++) list.push(j.colors["color" + i])
                t.walBg = j.special.background
                t.walColors = list
                t.wallpaper = j.wallpaper ?? ""
                t.ready = true
            } catch (e) {
                console.warn("Lock: could not parse colors.json — " + e)
                t.ready = false
            }
        }
        onLoadFailed: t.ready = false
    }

    // match the desktop's GTK font, as the hyprland shell's Gtk service does
    Process {
        running: true
        command: ["gsettings", "get", "org.gnome.desktop.interface", "font-name"]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = text.trim().replace(/^'|'$/g, "")
                const m = s.match(/^(.*?)\s+(\d+)$/)
                t.uiFont = m ? m[1] : s
            }
        }
    }

    PamContext {
        id: pam
        // swaylock's config is `auth include login` — the auth stack on its
        // own, which is exactly what a locker needs, and it is already present
        // and proven on this machine.
        config: "swaylock"

        onPamMessage: {
            if (responseRequired) respond(root.password)
            else if (message !== "") {
                root.status = message
                root.statusIsError = messageIsError
            }
        }

        onCompleted: result => {
            root.busy = false
            if (result === PamResult.Success) {
                root.password = ""
                root.status = ""
                lock.locked = false
                return
            }
            root.password = ""
            root.attempts += 1
            root.statusIsError = true
            root.status = result === PamResult.MaxTries ? "Too many attempts"
                        : result === PamResult.Error    ? "Authentication error"
                        : "Wrong password"
            shakeAll.restart()
        }

        onError: err => {
            root.busy = false
            root.password = ""
            root.statusIsError = true
            root.status = "Authentication unavailable (" + err + ")"
        }
    }

    // one timer, so every surface shakes together
    Timer { id: shakeAll; interval: 1; repeat: false }

    WlSessionLock {
        id: lock

        surface: WlSessionLockSurface {
            id: surface
            color: t.base

            // ---------- the wallpaper, dimmed ----------
            Image {
                id: shot
                anchors.fill: parent
                source: t.wallpaper !== "" ? "file://" + t.wallpaper : ""
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: Math.round(surface.width * Math.max(1, Screen.devicePixelRatio))
                asynchronous: true
                smooth: true
                mipmap: true
                visible: false
            }

            MultiEffect {
                anchors.fill: parent
                source: shot
                blurEnabled: true
                blur: 1.0
                blurMax: 48
                brightness: -0.45
                saturation: -0.2
                visible: shot.status === Image.Ready
            }

            // a ground under it, so a missing wallpaper is black rather than bare
            Rectangle {
                anchors.fill: parent
                color: t.base
                z: -1
            }

            // ---------- keyboard ----------
            Item {
                anchors.fill: parent
                focus: true
                Keys.onPressed: event => root.keyed(event)
                Component.onCompleted: forceActiveFocus()
                onVisibleChanged: if (visible) forceActiveFocus()
            }

            // ---------- the time ----------
            Column {
                id: clockCol
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.24
                spacing: 4

                SystemClock { id: clock; precision: SystemClock.Minutes }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: t.text
                    font.family: t.uiFont
                    font.pixelSize: 132
                    font.weight: Font.Medium
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
                    color: t.subtext
                    font.family: t.uiFont
                    font.pixelSize: t.fontSizeLarge
                }
            }

            // ---------- the prompt ----------
            Item {
                id: prompt
                anchors.horizontalCenter: parent.horizontalCenter
                y: clockCol.y + clockCol.height + 64
                width: 420
                height: field.height + 28

                // shake on a rejected password: the one piece of feedback that
                // needs no reading
                property real shake: 0
                x: shake
                Connections {
                    target: shakeAll
                    function onTriggered() { shakeAnim.restart() }
                }
                SequentialAnimation {
                    id: shakeAnim
                    loops: 2
                    NumberAnimation { target: prompt; property: "shake"; to:  9; duration: 45 }
                    NumberAnimation { target: prompt; property: "shake"; to: -9; duration: 45 }
                    NumberAnimation { target: prompt; property: "shake"; to:  0; duration: 45 }
                }

                Rectangle {
                    id: field
                    width: parent.width
                    height: 56
                    radius: t.radius
                    color: t.island
                    border.width: t.borderWidth
                    border.color: root.statusIsError ? t.red
                                : root.password !== "" ? t.selectionBorder : t.border

                    Behavior on border.color { ColorAnimation { duration: t.animFast } }

                    Text {
                        anchors { left: parent.left; leftMargin: t.padding + 4
                                  verticalCenter: parent.verticalCenter }
                        text: root.busy ? "󰔟" : "󰌾"
                        color: root.statusIsError ? t.red : t.accent
                        font.family: t.fontFamily
                        font.pixelSize: t.fontSizeLarge
                    }

                    // dots rather than a TextInput: the field lives on every
                    // screen but the password is one string, and a TextInput
                    // per surface would fight over which of them owns it
                    Row {
                        id: dots
                        anchors.centerIn: parent
                        spacing: 9
                        visible: root.password.length > 0

                        Repeater {
                            model: Math.min(root.password.length, 24)
                            delegate: Rectangle {
                                width: 9; height: 9; radius: 4.5
                                color: t.text
                                opacity: 0.9
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: root.password.length === 0
                        text: root.busy ? "" : "Password"
                        color: t.overlay
                        font.family: t.uiFont
                        font.pixelSize: t.fontSize
                    }
                }

                Text {
                    anchors { top: field.bottom; topMargin: 10
                              horizontalCenter: parent.horizontalCenter }
                    text: root.status
                    color: root.statusIsError ? t.red : t.subtext
                    font.family: t.uiFont
                    font.pixelSize: t.fontSize
                }
            }

            // ---------- who is logged in ----------
            Text {
                anchors { horizontalCenter: parent.horizontalCenter
                          bottom: parent.bottom; bottomMargin: 48 }
                text: Quickshell.env("USER") ? Quickshell.env("USER") : ""
                color: t.overlay
                font.family: t.uiFont
                font.pixelSize: t.fontSize
            }
        }
    }
}
