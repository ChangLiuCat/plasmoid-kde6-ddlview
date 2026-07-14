import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    // Holds the active/nearest deadline object for the panel display
    property var activeDeadline: null

    // Determine if the widget is located on a horizontal panel
    readonly property bool isHorizontalPanel: plasmoid.formFactor === PlasmaCore.Types.Horizontal

    // SINGLE MERGED Component.onCompleted block
    Component.onCompleted: {
        let editAction = plasmoid.action("editDeadlines");
        if (!editAction) {
            plasmoid.setAction("editDeadlines", "Edit Deadlines...", "configure");
        }
        loadDeadlines();
    }

    // Handle when the right-click menu action is clicked
    function actionTriggered(name) {
        if (name === "editDeadlines") {
            openEditDialog();
        }
    }

    // Helper to instantiate and open the edit dialog
    function openEditDialog() {
        let dialogComponent = Qt.createComponent("EditDialog.qml");
        if (dialogComponent.status === Component.Ready) {
            let dialog = dialogComponent.createObject(root, { "mainRoot": root });
            dialog.open();
        }
    }

    // Use a structured ListModel to prevent list flickering and delegate recreation
    ListModel {
        id: deadlinesModel
    }

    // Helper method for EditDialog to grab current deadlines as a JS Array safely
    function getDeadlinesArray() {
        let arr = [];
        for (let i = 0; i < deadlinesModel.count; i++) {
            let item = deadlinesModel.get(i);
            arr.push({
                "title": item.title,
                "phase": item.phase,
                "milestone": item.milestone,
                "date": item.date,
                "tz": item.tz
            });
        }
        return arr;
    }

    // Helper method for EditDialog to apply updated array back to ListModel
    function setDeadlinesArray(arr) {
        deadlinesModel.clear();
        for (let i = 0; i < arr.length; i++) {
            let item = arr[i];
            deadlinesModel.append({
                "title": item.title || "",
                "phase": item.phase || "",
                "milestone": item.milestone || "",
                "date": item.date || "",
                "tz": item.tz || "",
                "countdownStr": "",
                "diffMs": 0,
                "gifSource": "icons/90d-plus.gif"
            });
        }
        saveDeadlines();
        updateCountdowns();
    }

    Connections {
        target: plasmoid.configuration
        function onDeadlinesJsonChanged() {
            root.loadDeadlines();
        }
    }

    function loadDeadlines() {
        deadlinesModel.clear();
        let rawList = [];
        try {
            rawList = JSON.parse(plasmoid.configuration.deadlinesJson);
        } catch(e) {
            rawList = [];
        }

        for (let i = 0; i < rawList.length; i++) {
            let item = rawList[i];
            deadlinesModel.append({
                "title": item.title || "",
                "phase": item.phase || "",
                "milestone": item.milestone || "",
                "date": item.date || "",
                "tz": item.tz || "",
                "countdownStr": "",
                "diffMs": 0,
                "gifSource": "icons/90d-plus.gif"
            });
        }
        updateCountdowns();
    }

    function saveDeadlines() {
        let serialized = [];
        for (let i = 0; i < deadlinesModel.count; i++) {
            let item = deadlinesModel.get(i);
            serialized.push({
                "title": item.title,
                "phase": item.phase,
                "milestone": item.milestone,
                "date": item.date,
                "tz": item.tz
            });
        }
        plasmoid.configuration.deadlinesJson = JSON.stringify(serialized);
        if (typeof plasmoid.configuration.write === "function") {
            plasmoid.configuration.write();
        }
    }

    // High precision 1-second timer
    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.updateCountdowns()
    }

    function parseDeadlineDate(dateStr, tz) {
        let now = new Date();
        let targetYear = now.getFullYear();
        let cleanDate = dateStr.trim();

        let hasYear = /^\d{4}-/.test(cleanDate);
        let targetDate;

        if (hasYear) {
            targetDate = new Date(cleanDate);
        } else {
            targetDate = new Date(targetYear + "-" + cleanDate);
            if (targetDate < now) {
                targetDate = new Date((targetYear + 1) + "-" + cleanDate);
            }
        }

        let offsetMinutes = 0;
        if (tz === "AoE") {
            offsetMinutes = -12 * 60;
        } else if (tz.startsWith("+") || tz.startsWith("-")) {
            let parts = tz.match(/([+-])(\d{2}):?(\d{2})?/);
            if (parts) {
                let sign = parts[1] === "+" ? 1 : -1;
                let hrs = parseInt(parts[2]) || 0;
                let mins = parseInt(parts[3]) || 0;
                offsetMinutes = sign * (hrs * 60 + mins);
            }
        }

        let utc = targetDate.getTime() + (targetDate.getTimezoneOffset() * 60000);
        return new Date(utc + (offsetMinutes * 60000));
    }

    // Dynamic state mapper to return your icons paths
    function getGifForRemainingDays(days) {
        if (days >= 90) return "icons/90d-plus.gif";
        if (days >= 60) return "icons/60d-plus.gif";
        if (days >= 30) return "icons/30d-plus.gif";
        if (days >= 21) return "icons/21d-plus.gif";
        if (days >= 14) return "icons/14d-plus.gif";
        if (days >= 7)  return "icons/7d-plus.gif";
        return "icons/urgent-under7d.gif";
    }

    function updateCountdowns() {
        let now = new Date();
        let tempArray = [];

        // 1. Calculate and update each item using setProperty
        for (let i = 0; i < deadlinesModel.count; i++) {
            let item = deadlinesModel.get(i);
            let target = parseDeadlineDate(item.date, item.tz);
            let diffMs = target - now;
            let countdownStr = "";
            let remainingDays = 0;

            if (diffMs > 0) {
                let totalSecs = Math.floor(diffMs / 1000);
                remainingDays = Math.floor(totalSecs / 86400);
                let hours = Math.floor((totalSecs % 86400) / 3600);
                let mins = Math.floor((totalSecs % 3600) / 60);
                let secs = totalSecs % 60;
                countdownStr = remainingDays + "d " + hours + "h " + mins + "m " + secs + "s";
            } else {
                countdownStr = "Passed";
                remainingDays = -1;
            }

            // Always update Model using setProperty()
            deadlinesModel.setProperty(i, "countdownStr", countdownStr);
            deadlinesModel.setProperty(i, "diffMs", diffMs);
            deadlinesModel.setProperty(i, "gifSource", getGifForRemainingDays(remainingDays));

            tempArray.push({ index: i, diffMs: diffMs });
        }

        // 2. Sort the model index orders to prioritize nearest upcoming deadlines
        tempArray.sort((a, b) => {
            if (a.diffMs < 0 && b.diffMs >= 0) return 1;
            if (b.diffMs < 0 && a.diffMs >= 0) return -1;
            return a.diffMs - b.diffMs;
        });

        // Rearrange Model positions to match sorted index list
        for (let i = 0; i < tempArray.length; i++) {
            let oldIdx = tempArray[i].index;
            if (oldIdx !== i) {
                deadlinesModel.move(oldIdx, i, 1);
                // Update tracked indices after rearranging
                for (let j = 0; j < tempArray.length; j++) {
                    if (tempArray[j].index === i) {
                        tempArray[j].index = oldIdx;
                        break;
                    }
                }
                tempArray[i].index = i;
            }
        }

        // 3. Update active item shown in the top bar
        if (deadlinesModel.count > 0 && deadlinesModel.get(0).diffMs > 0) {
            let first = deadlinesModel.get(0);
            activeDeadline = {
                "title": first.title,
                "countdownStr": first.countdownStr,
                "gifSource": first.gifSource
            };
        } else {
            activeDeadline = null;
        }
    }

    // Compact View (Panel representation)
    compactRepresentation: MouseArea {
        onClicked: plasmoid.expanded = !plasmoid.expanded

        Layout.minimumWidth: root.isHorizontalPanel ? 210 : 160
        Layout.preferredWidth: root.isHorizontalPanel ? 240 : 180

        RowLayout {
            anchors.fill: parent
            spacing: 6
            anchors.leftMargin: 4
            anchors.rightMargin: 4

            AnimatedImage {
                id: compactGifIcon
                source: root.activeDeadline ? root.activeDeadline.gifSource : "icons/90d-plus.gif"
                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                Layout.preferredHeight: Kirigami.Units.iconSizes.small
                fillMode: Image.PreserveAspectFit
                playing: true
            }

            PlasmaComponents.Label {
                text: root.activeDeadline ? (root.activeDeadline.title + ": " + root.activeDeadline.countdownStr) : "No Deadlines"
                font.bold: true
                color: Kirigami.Theme.textColor
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Kirigami.Icon {
                source: "arrow-down"
                visible: root.isHorizontalPanel
                Layout.preferredWidth: 12
                Layout.preferredHeight: 12
                opacity: 0.7
            }
        }
    }

    // Expanded View (Dropdown Menu representation)
    fullRepresentation: Item {
        Layout.minimumWidth: 320
        Layout.preferredWidth: 340
        Layout.minimumHeight: 380
        Layout.preferredHeight: 400

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            PlasmaComponents.Label {
                text: "Active Deadlines"
                font.bold: true
                font.pixelSize: 14
            }

            ListView {
                id: listView
                Layout.fillWidth: true
                Layout.fillHeight: true
                model: deadlinesModel
                clip: true
                spacing: 6

                delegate: MouseArea {
                    width: listView.width
                    height: 52
                    hoverEnabled: true

                    Rectangle {
                        anchors.fill: parent
                        color: parent.containsMouse ? Kirigami.Theme.hoverColor : "transparent"
                        radius: 4

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 8

                            AnimatedImage {
                                source: model.gifSource
                                Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                                fillMode: Image.PreserveAspectFit
                                playing: true
                            }

                            ColumnLayout {
                                spacing: 2
                                Layout.fillWidth: true
                                PlasmaComponents.Label {
                                    text: model.title + (model.phase ? " (" + model.phase + ")" : "")
                                    font.bold: true
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                PlasmaComponents.Label {
                                    text: model.milestone + " — " + model.date + " " + model.tz
                                    font.pixelSize: 10
                                    opacity: 0.7
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }

                            PlasmaComponents.Label {
                                text: model.countdownStr
                                font.bold: true
                                font.family: "Monospace"
                                color: model.diffMs > 0 ? Kirigami.Theme.highlightColor : Kirigami.Theme.negativeTextColor
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true

                PlasmaComponents.Button {
                    text: "Configure Deadlines"
                    icon.name: "configure"
                    Layout.fillWidth: true
                    onClicked: root.openEditDialog()
                }
            }
        }
    }
}
