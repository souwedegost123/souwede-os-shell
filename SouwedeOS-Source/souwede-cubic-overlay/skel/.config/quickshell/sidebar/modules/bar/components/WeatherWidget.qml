import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services

RowLayout {
    id: root

    spacing: 2

    MaterialIcon {
        text: Weather.icon
        color: Colours.palette.m3secondary
        font.pixelSize: 20
    }

    StyledText {
        text: Weather.temp
        font.pixelSize: 12
        font.weight: Font.Medium
        color: Colours.palette.m3onSurface
    }
}
