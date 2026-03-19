import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    property string currentInterface: "none"
    property real downloadSpeed: 0
    property real uploadSpeed: 0
    property real totalDownload: 0
    property real totalUpload: 0

    // Hardcoded settings
    property int updateInterval: 500  // 0.1 seconds
    property bool useBits: false      // Use bytes (KB/s, MB/s)
    property real fontSizeMultiplier: 1.0

    preferredRepresentation: compactRepresentation

    compactRepresentation: CompactRepresentation {}
    fullRepresentation: FullRepresentation {}

    // Command executor for network monitoring
    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []

        onNewData: function(sourceName, data) {
            var stdout = data["stdout"]
            if (stdout) {
                var trimmed = stdout.trim()
                var parts = trimmed.split("|")
                if (parts.length === 5) {
                    currentInterface = parts[0]
                    downloadSpeed = parseFloat(parts[1]) || 0
                    uploadSpeed = parseFloat(parts[2]) || 0
                    totalDownload = parseFloat(parts[3]) || 0
                    totalUpload = parseFloat(parts[4]) || 0
                }
            }
            disconnectSource(sourceName)
        }
    }

    Timer {
        id: updateTimer
        interval: root.updateInterval
        running: true
        repeat: true
        triggeredOnStart: true

        onTriggered: {
            var scriptPath = Qt.resolvedUrl("../code/netmonitor.sh").toString().replace("file://", "")
            executable.connectSource(scriptPath)
        }
    }

    function formatSpeed(bytesPerSec) {
        var value = bytesPerSec

        if (root.useBits) {
            value = value * 8  // Convert bytes to bits
        }

        var units = root.useBits ? ["b/s", "Kb/s", "Mb/s", "Gb/s"] : ["B/s", "KB/s", "MB/s", "GB/s"]
        var unitIndex = 0

        while (value >= 1024 && unitIndex < units.length - 1) {
            value = value / 1024
            unitIndex++
        }

        return value.toFixed(2) + " " + units[unitIndex]
    }

    function formatBytes(bytes) {
        var value = bytes
        var units = ["B", "KB", "MB", "GB", "TB"]
        var unitIndex = 0

        while (value >= 1024 && unitIndex < units.length - 1) {
            value = value / 1024
            unitIndex++
        }

        return value.toFixed(2) + " " + units[unitIndex]
    }

    component CompactRepresentation: Item {
        id: compact

        // Tighter fixed width
        Layout.minimumWidth: contentLayout.implicitWidth
        Layout.maximumWidth: Kirigami.Units.gridUnit * 5
        Layout.preferredWidth: Kirigami.Units.gridUnit * 5
        Layout.minimumHeight: contentLayout.implicitHeight + Kirigami.Units.smallSpacing * 2
        Layout.preferredHeight: contentLayout.implicitHeight + Kirigami.Units.smallSpacing * 2

        MouseArea {
            anchors.fill: parent
            onClicked: root.expanded = !root.expanded
        }

        ColumnLayout {
            id: contentLayout
            anchors.centerIn: parent
            spacing: 2

            // Download speed
            RowLayout {
                spacing: Kirigami.Units.smallSpacing

                Label {
                    text: "↓"
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * root.fontSizeMultiplier
                    color: Kirigami.Theme.textColor
                }

                Label {
                    text: root.formatSpeed(root.downloadSpeed)
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * root.fontSizeMultiplier
                    color: Kirigami.Theme.textColor
                    font.family: "monospace"
                }
            }

            // Upload speed
            RowLayout {
                spacing: Kirigami.Units.smallSpacing

                Label {
                    text: "↑"
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * root.fontSizeMultiplier
                    color: Kirigami.Theme.textColor
                }

                Label {
                    text: root.formatSpeed(root.uploadSpeed)
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * root.fontSizeMultiplier
                    color: Kirigami.Theme.textColor
                    font.family: "monospace"
                }
            }
        }
    }

    component FullRepresentation: Item {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 20
        Layout.preferredHeight: Kirigami.Units.gridUnit * 15

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Heading {
                text: "Network Speed Monitor"
                level: 2
                Layout.alignment: Qt.AlignHCenter
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }

            // Interface info
            RowLayout {
                spacing: Kirigami.Units.smallSpacing

                Label {
                    text: "Interface:"
                    font.bold: true
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                }

                Label {
                    text: root.currentInterface
                    font.family: "monospace"
                }
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }

            // Current speeds
            Kirigami.Heading {
                text: "Current Speed"
                level: 3
            }

            RowLayout {
                spacing: Kirigami.Units.smallSpacing

                Label {
                    text: "Download (↓):"
                    font.bold: true
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                }

                Label {
                    text: root.formatSpeed(root.downloadSpeed)
                    font.family: "monospace"
                    color: Kirigami.Theme.positiveTextColor
                }
            }

            RowLayout {
                spacing: Kirigami.Units.smallSpacing

                Label {
                    text: "Upload (↑):"
                    font.bold: true
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                }

                Label {
                    text: root.formatSpeed(root.uploadSpeed)
                    font.family: "monospace"
                    color: Kirigami.Theme.neutralTextColor
                }
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }

            // Total transferred
            Kirigami.Heading {
                text: "Session Total"
                level: 3
            }

            RowLayout {
                spacing: Kirigami.Units.smallSpacing

                Label {
                    text: "Downloaded:"
                    font.bold: true
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                }

                Label {
                    text: root.formatBytes(root.totalDownload)
                    font.family: "monospace"
                }
            }

            RowLayout {
                spacing: Kirigami.Units.smallSpacing

                Label {
                    text: "Uploaded:"
                    font.bold: true
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                }

                Label {
                    text: root.formatBytes(root.totalUpload)
                    font.family: "monospace"
                }
            }

            Item {
                Layout.fillHeight: true
            }

            Label {
                text: "Update interval: 0.1s (100ms)"
                opacity: 0.6
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }
}
