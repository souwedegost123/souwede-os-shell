import QtQuick
QtObject {
    property double _start: Date.now()
    function restart() { _start = Date.now() }
    function elapsed() { return Date.now() - _start }
}
