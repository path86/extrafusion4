import QtQuick
import eHarmful 1.0

// Window root for the standalone .ehv generator.  The Theme Manager was
// written as an in-editor overlay; here it is the whole application window,
// opened immediately and closed with the window's own close button.
Rectangle {
    id: root

    color: OvTheme.bg

    OvThemeManager {
        id: manager
        anchors.fill: parent
        visible: true
        onClosed: Qt.quit ()
    }

    Component.onCompleted: manager.open ()
}
