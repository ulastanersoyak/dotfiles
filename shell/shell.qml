// Started with:  qs -p <repo>/shell
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {}
    }

    Panel {}
    Launcher {}
    Overview {}
    NotificationPopups {}
    Osd { id: osd }
    PowerPolicy {}

    // Keybindings talk to the shell through this:
    //   qs -p <repo>/shell ipc call shell panel wifi
    IpcHandler {
        target: "shell"

        // wifi, bluetooth, gpu, audio, power, notifications, calendar, display
        function panel(name: string): void { Ui.toggle(name); }
        // apps, clipboard, keys
        function launcher(mode: string): void { Ui.toggleLauncher(mode, ""); }
        function overview(): void { Ui.toggleOverview(); }
        function find(mode: string, query: string): void { Ui.toggleLauncher(mode, query); }
        function close(): void { Ui.close(); }
        // What is open: "panel:wifi", "launcher:apps" or "none".
        function state(): string {
            return Ui.panel !== "" ? "panel:" + Ui.panel : Ui.launcher !== "" ? "launcher:" + Ui.launcher : "none";
        }
        function brightness(): void { osd.brightness(); }
        function dnd(): void { Notifs.dnd = !Notifs.dnd; }
        // layout: right, left, mirror, only, off, auto
        function screen(name: string, layout: string): void { Displays.set(name, layout); }
        function presenting(): void { Ui.setPresenting(!Ui.presenting); }
        // Shows a sample notification without going through D-Bus.
        function sample(summary: string, body: string): void {
            Notifs.add("merc", summary, body, false, 0, null);
        }
    }
}
