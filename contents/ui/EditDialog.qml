import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.core as PlasmaCore

Controls.Dialog {
    id: editDialog
    title: "Configure Deadlines"
    modal: true

    // Safety dimensions
    width: 520
    height: 540

    anchors.centerIn: Overlay.overlay

    property var mainRoot: null
    property var localDeadlines: []

    Component.onCompleted: {
        // Safely fetch data using the main widget's API
        localDeadlines = JSON.parse(JSON.stringify(mainRoot.getDeadlinesArray()));
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 12

        // Help Box
        Rectangle {
            Layout.fillWidth: true
            height: 45
            color: "transparent"
            border.color: PlasmaCore.Theme.textColor
            border.width: 1
            opacity: 0.8
            radius: 4
            PlasmaComponents.Label {
                anchors.centerIn: parent
                text: "💡 Tip: Leave year unset (e.g. '07-12 23:59') for recurring deadlines."
                font.pixelSize: 10
            }
        }

        // Live Config Editor List
        ListView {
            id: localList
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: editDialog.localDeadlines
            clip: true
            spacing: 10

            delegate: Rectangle {
                id: rowBackground
                width: localList.width
                height: 100
                border.color: modelData.isValid === false ? PlasmaCore.Theme.negativeTextColor : PlasmaCore.Theme.buttonFocusColor
                border.width: 1
                color: "transparent"
                radius: 4

                // Animation for visual feedback when confirming
                SequentialAnimation on color {
                    id: flashAnimation
                    running: false
                    ColorAnimation { from: "transparent"; to: "#1E4620"; duration: 200 }
                    ColorAnimation { from: "#1E4620"; to: "transparent"; duration: 400 }
                }

                GridLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    columns: 4
                    rowSpacing: 4
                    columnSpacing: 8

                    // Title
                    Controls.TextField {
                        placeholderText: "Title"
                        text: modelData.title || ""
                        Layout.fillWidth: true
                        onTextChanged: {
                            editDialog.localDeadlines[index].title = text;
                        }
                    }

                    // Phase
                    Controls.TextField {
                        placeholderText: "Phase (Optional)"
                        text: modelData.phase || ""
                        Layout.fillWidth: true
                        onTextChanged: {
                            editDialog.localDeadlines[index].phase = text;
                        }
                    }

                    // Milestone
                    Controls.TextField {
                        placeholderText: "Milestone"
                        text: modelData.milestone || ""
                        Layout.fillWidth: true
                        onTextChanged: {
                            editDialog.localDeadlines[index].milestone = text;
                        }
                    }

                    // Individual Row Action Buttons (Confirm & Delete)
                    ColumnLayout {
                        Layout.rowSpan: 2
                        spacing: 4
                        Layout.alignment: Qt.AlignVCenter

                        // Confirm / Validate Button for this row
                        PlasmaComponents.Button {
                            icon.name: "dialog-ok"
                            text: ""
                            font.bold: true
                            onClicked: {
                                let targetItem = editDialog.localDeadlines[index];
                                let dateStr = targetItem.date.trim();
                                let hasYear = /^\d{4}-/.test(dateStr);
                                let regex = hasYear ? /^\d{4}-\d{2}-\d{2}\s\d{2}:\d{2}$/ : /^\d{2}-\d{2}\s\d{2}:\d{2}$/;

                                if (regex.test(dateStr)) {
                                    targetItem.isValid = true;
                                    rowBackground.border.color = PlasmaCore.Theme.buttonFocusColor;
                                    flashAnimation.start(); // Green success flash
                                } else {
                                    targetItem.isValid = false;
                                    rowBackground.border.color = PlasmaCore.Theme.negativeTextColor;
                                }

                                localList.model = []; // Force ui refresh
                                localList.model = editDialog.localDeadlines;
                            }
                        }

                        // Delete Button
                        PlasmaComponents.Button {
                            icon.name: "delete"
                            onClicked: {
                                editDialog.localDeadlines.splice(index, 1);
                                localList.model = []; // Force ui refresh
                                localList.model = editDialog.localDeadlines;
                            }
                        }
                    }

                    // Date Input
                    Controls.TextField {
                        placeholderText: "MM-DD HH:MM (or YYYY-MM-DD HH:MM)"
                        text: modelData.date || ""
                        Layout.fillWidth: true
                        onTextChanged: {
                            editDialog.localDeadlines[index].date = text;
                            editDialog.localDeadlines[index].isValid = true; // reset error state on type
                        }
                    }

                    // Timezone Input
                    Controls.TextField {
                        placeholderText: "TZ Offset (e.g., AoE, +08)"
                        text: modelData.tz || ""
                        Layout.fillWidth: true
                        onTextChanged: {
                            editDialog.localDeadlines[index].tz = text;
                        }
                    }

                    // Feedback Warning Label under inputs if format is bad
                    PlasmaComponents.Label {
                        text: modelData.isValid === false ? "⚠️ Format must be MM-DD HH:MM or YYYY-MM-DD HH:MM" : ""
                        font.pixelSize: 9
                        color: PlasmaCore.Theme.negativeTextColor
                        Layout.columnSpan: 3
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true

            PlasmaComponents.Button {
                text: "Add Custom Entry"
                icon.name: "list-add"
                onClicked: {
                    editDialog.localDeadlines.push({
                        title: "New Deadline",
                        phase: "",
                        milestone: "Submission",
                        date: "01-01 12:00",
                        tz: "AoE",
                        isValid: true
                    });
                    localList.model = [];
                    localList.model = editDialog.localDeadlines;
                }
            }

            Item { Layout.fillWidth: true }

            PlasmaComponents.Button {
                text: "Cancel"
                onClicked: editDialog.close()
            }

            PlasmaComponents.Button {
                text: "Save & Apply"
                highlighted: true
                onClicked: {
                    // Strips validation helper attributes before committing changes to memory
                    let sanitized = editDialog.localDeadlines.map(item => {
                        let clone = Object.assign({}, item);
                        delete clone.isValid;
                        return clone;
                    });

                    // Assign elements back to main widget using the helper API
                    mainRoot.setDeadlinesArray(sanitized);
                    editDialog.close();
                }
            }
        }
    }
}
