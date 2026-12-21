import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    width: 800
    height: 900
    minimumWidth: 420
    minimumHeight: 620
    visible: true
    title: qsTr("Drive Mount")
    color: "#10151e"
    property int page: 0
    property string selectedUuid: ""
    property string selectedName: ""
    property string selectedDevice: ""
    property string selectedFs: ""
    property string selectedSize: ""
    property string mountPath: "/mnt/storage"

    Connections {
        target: backend
        function onSetupFinished(success, message) {
            if (success) window.page = 3
            else errorDialog.text = message, errorDialog.open()
        }
    }

    Dialog {
        id: errorDialog
        property string text: ""
        modal: true
        title: qsTr("Couldn’t set up the drive")
        standardButtons: Dialog.Ok
        anchors.centerIn: Overlay.overlay
        contentItem: Label { text: errorDialog.text; wrapMode: Text.WordWrap; width: Math.min(window.width - 64, 480); font.pixelSize: 17 }
    }

    header: ToolBar {
        height: 72
        background: Rectangle { color: "#151d29"; border.color: "#2b394d" }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; spacing: 8
            Label { text: "▤"; font.pixelSize: 25; color: "#00c9b5" }
            Label { text: qsTr("Drive Mount"); font.pixelSize: 19; font.bold: true; color: "#f5f7fb" }
            Item { Layout.fillWidth: true }
            Image {
                source: "qrc:/cachyos-automount/cachyos-logo.svg"
                sourceSize.width: 30; sourceSize.height: 30
                Layout.preferredWidth: 25; Layout.preferredHeight: 25
                fillMode: Image.PreserveAspectFit
                Accessible.name: qsTr("CachyOS logo")
            }
            ColumnLayout {
                spacing: 1
                Label { text: qsTr("For CachyOS"); color: "#d8fff8"; font.pixelSize: 12; font.bold: true }
                Label { text: qsTr("Community app · unofficial"); color: "#8fa8aa"; font.pixelSize: 10 }
            }
            ToolButton { text: qsTr("Refresh"); font.pixelSize: 15; onClicked: backend.refresh() }
        }
    }

    StackLayout {
        id: pages
        anchors.fill: parent
        anchors.margins: 20
        anchors.bottomMargin: 108
        currentIndex: window.page

        // 1: choose a partition
        ColumnLayout {
            spacing: 16
            Label { text: qsTr("Which drive do you want to use?"); color: "#f5f7fb"; font.pixelSize: Math.min(32, window.width * 0.055); font.bold: true; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            Label { text: qsTr("Choose a drive to make it available automatically whenever your handheld starts."); color: "#a9b7ca"; font.pixelSize: 17; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            Label { text: qsTr("AVAILABLE DRIVES"); color: "#a9b7ca"; font.pixelSize: 14; font.bold: true; Layout.topMargin: 8 }
            ListView {
                id: driveList
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12; clip: true
                model: backend.drives
                delegate: ItemDelegate {
                    required property var modelData
                    width: driveList.width; height: 104
                    highlighted: window.selectedUuid === modelData.uuid
                    background: Rectangle {
                        radius: 20
                        color: highlighted ? "#153537" : "#1a2230"
                        border.width: highlighted ? 2 : 1
                        border.color: highlighted ? "#25d4c3" : "#344257"
                    }
                    contentItem: RowLayout {
                        spacing: 14
                        Rectangle { Layout.preferredWidth: 54; Layout.preferredHeight: 54; radius: 17; color: "#2b394e"
                            Label { anchors.centerIn: parent; text: "▤"; font.pixelSize: 25; color: "#61e3d6" } }
                        ColumnLayout { Layout.fillWidth: true; spacing: 4
                            Label { text: modelData.name; color: "#f5f7fb"; font.pixelSize: 18; font.bold: true; elide: Text.ElideRight; Layout.fillWidth: true }
                            Label { text: modelData.kind + " · " + modelData.fstype + "\n" + modelData.device; color: "#a9b7ca"; font.pixelSize: 14; lineHeight: 1.1; elide: Text.ElideMiddle; Layout.fillWidth: true }
                        }
                        ColumnLayout { spacing: 5; Layout.alignment: Qt.AlignVCenter
                            Label { text: modelData.size; color: "#e5ebf4"; font.pixelSize: 15 }
                            RadioButton { checked: window.selectedUuid === modelData.uuid; Layout.alignment: Qt.AlignHCenter; indicator.width: 26; indicator.height: 26 }
                        }
                    }
                    onClicked: {
                        window.selectedUuid = modelData.uuid
                        window.selectedName = modelData.name
                        window.selectedDevice = modelData.device
                        window.selectedFs = modelData.fstype === "ntfs" ? "ntfs3" : modelData.fstype
                        window.selectedSize = modelData.size
                        window.mountPath = backend.suggestedPath(modelData.name)
                    }
                }
                Label { anchors.centerIn: parent; visible: backend.drives.length === 0; text: backend.status; color: "#a9b7ca"; font.pixelSize: 17; wrapMode: Text.WordWrap; width: parent.width * 0.9; horizontalAlignment: Text.AlignHCenter }
            }
            Rectangle { Layout.fillWidth: true; radius: 17; color: "#1d2939"; border.color: "#34465f"; implicitHeight: safetyText.implicitHeight + 24
                Label { id: safetyText; anchors.fill: parent; anchors.margins: 12; text: qsTr("✓  System drives are hidden. Drives are identified by their UUID."); color: "#c5d6ed"; font.pixelSize: 14; wrapMode: Text.WordWrap; verticalAlignment: Text.AlignVCenter }
            }
        }

        // 2: path selection
        Flickable {
            contentHeight: locationColumn.implicitHeight; clip: true
            ColumnLayout {
                id: locationColumn; width: pages.width; spacing: 18
                Label { text: qsTr("Where should the drive appear?"); color: "#f5f7fb"; font.pixelSize: Math.min(32, window.width * 0.055); font.bold: true; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Label { text: qsTr("Choose a folder. Your files will be available there after each startup."); color: "#a9b7ca"; font.pixelSize: 17; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Rectangle { Layout.fillWidth: true; implicitHeight: 86; radius: 19; color: "#1a2230"; border.color: "#344257"
                    RowLayout { anchors.fill: parent; anchors.margins: 14; spacing: 14
                        Label { text: "▤"; font.pixelSize: 26; color: "#61e3d6" }
                        ColumnLayout { Layout.fillWidth: true
                            Label { text: window.selectedName; color: "#f5f7fb"; font.pixelSize: 18; font.bold: true }
                            Label { text: window.selectedDevice + " · " + window.selectedFs; color: "#a9b7ca"; font.pixelSize: 14 }
                        }
                        Label { text: window.selectedSize; color: "#e5ebf4"; font.pixelSize: 15 }
                    }
                }
                Label { text: qsTr("FOLDER LOCATION"); color: "#dfe7f2"; font.pixelSize: 15; font.bold: true; Layout.topMargin: 8 }
                TextField { id: pathEntry; text: window.mountPath; onTextChanged: window.mountPath = text; Layout.fillWidth: true; Layout.minimumHeight: 66; font.pixelSize: 20; selectByMouse: true; placeholderText: "/mnt/storage"; inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText }
                Label { text: qsTr("Suggested path: %1").arg(window.mountPath); color: "#91a3ba"; font.pixelSize: 14; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                Rectangle { Layout.fillWidth: true; radius: 17; color: "#1d2939"; border.color: "#34465f"; implicitHeight: safeDefaults.implicitHeight + 28
                    Label { id: safeDefaults; anchors.fill: parent; anchors.margins: 14; text: qsTr("✓  Recommended settings are chosen automatically. No advanced options needed."); color: "#c5d6ed"; font.pixelSize: 15; wrapMode: Text.WordWrap; verticalAlignment: Text.AlignVCenter }
                }
            }
        }

        // 3: final review
        ColumnLayout {
            spacing: 18
            Label { text: qsTr("Ready to set up your drive"); color: "#f5f7fb"; font.pixelSize: Math.min(32, window.width * 0.055); font.bold: true; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            Label { text: qsTr("Check these details. The drive will mount automatically at startup."); color: "#a9b7ca"; font.pixelSize: 17; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            Rectangle {
                Layout.fillWidth: true; implicitHeight: reviewContent.implicitHeight + 30; radius: 20; color: "#1a2230"; border.color: "#344257"
                ColumnLayout { id: reviewContent; anchors.fill: parent; anchors.margins: 18; spacing: 14
                    Label { text: qsTr("DRIVE"); color: "#a9b7ca"; font.pixelSize: 13; font.bold: true }
                    Label { text: window.selectedName + " · " + window.selectedSize; color: "#f5f7fb"; font.pixelSize: 19; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    Rectangle { Layout.fillWidth: true; height: 1; color: "#344257" }
                    Label { text: qsTr("MOUNT LOCATION"); color: "#a9b7ca"; font.pixelSize: 13; font.bold: true }
                    Label { text: window.mountPath; color: "#f5f7fb"; font.pixelSize: 19; wrapMode: Text.WrapAnywhere; Layout.fillWidth: true }
                    Rectangle { Layout.fillWidth: true; height: 1; color: "#344257" }
                    Label { text: qsTr("FILESYSTEM"); color: "#a9b7ca"; font.pixelSize: 13; font.bold: true }
                    Label { text: window.selectedFs; color: "#f5f7fb"; font.pixelSize: 19 }
                }
            }
            Rectangle { Layout.fillWidth: true; radius: 17; color: "#1d2939"; border.color: "#34465f"; implicitHeight: reviewNote.implicitHeight + 28
                Label { id: reviewNote; anchors.fill: parent; anchors.margins: 14; text: qsTr("You’ll approve this change once in the system dialog."); color: "#c5d6ed"; font.pixelSize: 15; wrapMode: Text.WordWrap; verticalAlignment: Text.AlignVCenter }
            }
            Item { Layout.fillHeight: true }
        }

        // 4: success
        ColumnLayout {
            spacing: 18
            Item { Layout.fillHeight: true }
            Rectangle { Layout.alignment: Qt.AlignHCenter; width: 82; height: 82; radius: 41; color: "#1e4a43"; border.color: "#397c6f"
                Label { anchors.centerIn: parent; text: "✓"; color: "#8de0c2"; font.pixelSize: 42 }
            }
            Label { text: qsTr("Your drive is ready"); color: "#f5f7fb"; font.pixelSize: 32; font.bold: true; horizontalAlignment: Text.AlignHCenter; Layout.fillWidth: true }
            Label { text: qsTr("It will be available at %1 after each startup.").arg(window.mountPath); color: "#a9b7ca"; font.pixelSize: 18; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; Layout.fillWidth: true }
            Item { Layout.fillHeight: true }
        }
    }

    footer: ToolBar {
        height: 76
        background: Rectangle { color: "#141b26"; border.color: "#2b394d" }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16; spacing: 10
            Button { text: qsTr("Back"); visible: window.page > 0 && window.page < 3; Layout.preferredWidth: 108; Layout.preferredHeight: 54; Layout.minimumHeight: 50; Layout.alignment: Qt.AlignVCenter; font.pixelSize: 16; onClicked: window.page--
                background: Rectangle { radius: 14; color: parent.down ? "#253844" : "#202a39"; border.color: "#3b6060" }
                contentItem: Label { text: parent.text; color: "#d8fff8"; font: parent.font; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            }
            Item { Layout.fillWidth: true }
            Button {
                visible: window.page === 0 || window.page === 1
                text: qsTr("Continue")
                enabled: window.page !== 0 || window.selectedUuid !== ""
                Layout.preferredWidth: 164; Layout.preferredHeight: 54; Layout.minimumHeight: 50; Layout.alignment: Qt.AlignVCenter; font.pixelSize: 16
                background: Rectangle { radius: 14; color: parent.enabled ? (parent.down ? "#009d91" : "#25d4c3") : "#34504f" }
                contentItem: Label { text: parent.text; color: parent.enabled ? "#092322" : "#91aaa8"; font.pixelSize: parent.font.pixelSize; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                onClicked: { if (window.page === 0) window.page = 1; else { Qt.inputMethod.hide(); window.page = 2 } }
            }
            Button {
                visible: window.page === 2
                text: backend.busy ? qsTr("Setting up…") : qsTr("Set up drive")
                enabled: !backend.busy
                Layout.preferredWidth: 184; Layout.preferredHeight: 54; Layout.minimumHeight: 50; Layout.alignment: Qt.AlignVCenter; font.pixelSize: 16
                background: Rectangle { radius: 14; color: parent.enabled ? (parent.down ? "#009d91" : "#25d4c3") : "#34504f" }
                contentItem: Label { text: parent.text; color: parent.enabled ? "#092322" : "#91aaa8"; font.pixelSize: parent.font.pixelSize; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                onClicked: backend.setup(window.selectedUuid, window.mountPath)
            }
            Button { visible: window.page === 3; text: qsTr("Done"); Layout.preferredWidth: 136; Layout.preferredHeight: 54; Layout.minimumHeight: 50; Layout.alignment: Qt.AlignVCenter; font.pixelSize: 16; onClicked: Qt.quit()
                background: Rectangle { radius: 14; color: "#25d4c3" }
                contentItem: Label { text: parent.text; color: "#092322"; font.pixelSize: parent.font.pixelSize; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            }
        }
    }

    Component.onCompleted: {
        if (backend.drives.length > 0) {
            const d = backend.drives[0]
            selectedUuid = d.uuid; selectedName = d.name; selectedDevice = d.device
            selectedFs = d.fstype === "ntfs" ? "ntfs3" : d.fstype
            selectedSize = d.size; mountPath = backend.suggestedPath(d.name)
        }
    }
}
