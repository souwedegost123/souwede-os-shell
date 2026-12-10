pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.Models
import qs.services
import qs.utils

Searcher {
    id: root

    readonly property string currentNamePath: `${Paths.state}/wallpaper/path.txt`
    readonly property list<string> smartArg: GlobalConfig.services.smartScheme ? [] : ["--no-smart"]
    readonly property string fallback: Quickshell.shellPath("assets/wallpaper.webp")

    property bool showPreview: false
    readonly property string current: showPreview ? previewPath : actualCurrent
    property string previewPath
    property string actualCurrent
    property bool previewColourLock
    property bool pendingPreviewClear

    function getCategoryFor(w: FileSystemEntry): string {
        let category = w.parentDir.slice(Paths.wallsdir.length + 1);
        if (category.includes("/"))
            category = category.slice(0, category.indexOf("/"));
        return category;
    }

    function setRandom(): void {
        const walls = list.filter(w => w && w.path);
        if (walls.length > 0) setWallpaper(walls[Math.floor(Math.random() * walls.length)].path);
        else Quickshell.execDetached(["caelestia", "wallpaper", "-r", ...smartArg]);
    }

    function setWallpaper(path: string): void {
        actualCurrent = path;
        Quickshell.execDetached(["caelestia", "wallpaper", "-f", path, ...smartArg]);
        // Souwede fallback: apply wallpaper directly too
        Quickshell.execDetached(["sh","-c",
            "mkdir -p ~/.config/souwede && printf %s " + JSON.stringify(path) + " > ~/.config/souwede/wallpaper; " +
            "enabled=$(cat ~/.config/souwede/wallpaper-enabled 2>/dev/null || echo 1); " +
            "dyn=$(cat ~/.config/souwede/dynamic-color 2>/dev/null || echo 0); " +
            "if [ \"$dyn\" = '1' ]; then " +
            "  mode=$(cat ~/.config/souwede/theme-mode 2>/dev/null || echo dark); " +
            "  caelestia scheme set -n dynamic -m $mode >/dev/null 2>&1 || true; " +
            "  caelestia wallpaper -f " + JSON.stringify(path) + " >/dev/null 2>&1 || true; " +
            "fi; " +
            "if [ \"$enabled\" != 0 ]; then pkill -x swaybg 2>/dev/null; " +
            "  if command -v swww >/dev/null 2>&1; then swww img " + JSON.stringify(path) + " --transition-type grow --transition-duration 1; " +
            "  elif command -v swaybg >/dev/null 2>&1; then swaybg -i " + JSON.stringify(path) + " -m fill >/dev/null 2>&1 & " +
            "  elif command -v hyprctl >/dev/null 2>&1; then hyprctl hyprpaper preload " + JSON.stringify(path) + " && hyprctl hyprpaper wallpaper ', " + JSON.stringify(path) + "'; fi; " +
            "fi"
        ]);
    }

    function preview(path: string): void {
        previewPath = path;
        showPreview = true;

        if (Colours.scheme === "dynamic")
            getPreviewColoursProc.running = true;
    }

    function stopPreview(): void {
        showPreview = false;
        if (previewColourLock)
            pendingPreviewClear = true;
        else
            Colours.showPreview = false;
    }

    onPreviewColourLockChanged: {
        if (!previewColourLock && pendingPreviewClear)
            Colours.showPreview = false;
    }

    list: wallpapers.entries
    key: "relativePath"
    useFuzzy: GlobalConfig.launcher.useFuzzy.wallpapers
    extraOpts: useFuzzy ? ({}) : ({
            forward: false
        })

    IpcHandler {
        function get(): string {
            return root.actualCurrent;
        }

        function set(path: string): void {
            root.setWallpaper(path);
        }

        function list(): string {
            return root.list.map(w => w.path).join("\n");
        }

        target: "wallpaper"
    }

    FileView {
        path: root.currentNamePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            let wall = text().trim();
            if (!wall) {
                wall = root.fallback;
                Quickshell.execDetached(["caelestia", "wallpaper", "-f", root.fallback, ...root.smartArg]);
            }
            root.actualCurrent = wall;
            root.previewColourLock = false;
        }
        onLoadFailed: {
            root.actualCurrent = root.fallback;
            root.previewColourLock = false;
            Quickshell.execDetached(["caelestia", "wallpaper", "-f", root.fallback, ...root.smartArg]);
        }
    }

    FileSystemModel {
        id: wallpapers

        recursive: true
        path: Paths.wallsdir
        filter: FileSystemModel.Images | FileSystemModel.Videos
    }

    Process {
        id: getPreviewColoursProc

        command: ["caelestia", "wallpaper", "-p", root.previewPath, ...root.smartArg]
        stdout: StdioCollector {
            onStreamFinished: {
                Colours.load(text, true);
                Colours.showPreview = true;
            }
        }
    }
}
