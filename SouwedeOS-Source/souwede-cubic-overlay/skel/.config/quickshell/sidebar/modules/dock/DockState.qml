pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool pinned: true
    property var pinnedApps: []

    readonly property string statePath: `${Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")}/caelestia/dock.json`

    function save(): void {
        fileView.setText(JSON.stringify({ pinned: root.pinned, pinnedApps: root.pinnedApps }, null, 2));
    }

    function isPinned(appId: string): bool {
        return pinnedApps.indexOf(appId) !== -1;
    }

    function pin(appId: string): void {
        if (!appId || isPinned(appId))
            return;
        pinnedApps = [...pinnedApps, appId];
        save();
    }

    function unpin(appId: string): void {
        pinnedApps = pinnedApps.filter(id => id !== appId);
        save();
    }

    function togglePin(appId: string): void {
        isPinned(appId) ? unpin(appId) : pin(appId);
    }

    function move(appId: string, toIndex: int): void {
        const from = pinnedApps.indexOf(appId);
        if (from === -1)
            return;
        const arr = [...pinnedApps];
        arr.splice(from, 1);
        const clamped = Math.max(0, Math.min(toIndex, arr.length));
        arr.splice(clamped, 0, appId);
        pinnedApps = arr;
        save();
    }

    FileView {
        id: fileView
        path: root.statePath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (typeof data.pinned === "boolean")
                    root.pinned = data.pinned;
                if (Array.isArray(data.pinnedApps))
                    root.pinnedApps = data.pinnedApps;
            } catch (e) {
                root.save();
            }
        }
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound)
                root.save();
        }
    }
}
