"""A check for a real Mac (the GitHub build runs it; it needs no WoW):

    python tests/mac_box_check.py

A stand-in game goes full screen in its own Space, then the translation box
opens over it, the way it does next to the addon's window. The game must stay
the app in front the whole time, and the box must be on the screen with it.
As a control, pywebview's own show() is called at the end: that one does take
the front, so the check would notice.
"""

import json
import os
import subprocess
import sys
import time

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "app"))


def game():
    """The stand-in: one full-screen window for half a minute."""
    import AppKit
    from PyObjCTools import AppHelper
    app = AppKit.NSApplication.sharedApplication()
    app.setActivationPolicy_(0)
    win = AppKit.NSWindow.alloc().initWithContentRect_styleMask_backing_defer_(
        AppKit.NSMakeRect(100, 100, 700, 500), 15, AppKit.NSBackingStoreBuffered, False)
    win.setTitle_("Stand-in game")
    win.setBackgroundColor_(AppKit.NSColor.systemGreenColor())
    win.setCollectionBehavior_(1 << 7)   # may go full screen in its own Space
    win.makeKeyAndOrderFront_(None)
    app.activateIgnoringOtherApps_(True)
    AppHelper.callLater(1.5, win.toggleFullScreen_, None)
    AppHelper.callLater(60, app.terminate_, None)
    app.run()


def main():
    import AppKit
    import Quartz
    import webview
    import bridge
    import macutil
    import overlay_web

    report = {}
    child = subprocess.Popen([sys.executable, os.path.abspath(__file__), "--game"])

    def front():
        app = macutil._frontmost()
        return int(app.processIdentifier()) if app else 0

    def wait(test, seconds):
        end = time.time() + seconds
        while time.time() < end:
            if test():
                return True
            time.sleep(0.1)
        return False

    window = webview.create_window("Box check", html="<p>the app's own window</p>", width=500, height=400)
    box = overlay_web.WebOverlay("en", area=lambda: (0, 0, 1000, 700), in_front=lambda: front() == child.pid,
                                 sound=False)
    box.start()

    def check():
        time.sleep(4)
        if front() != child.pid:   # like clicking the game
            game_app = AppKit.NSRunningApplication.runningApplicationWithProcessIdentifier_(child.pid)
            if game_app:
                game_app.activateWithOptions_(AppKit.NSApplicationActivateIgnoringOtherApps)
        report["game_in_front_first"] = wait(lambda: front() == child.pid, 15)
        time.sleep(3)              # the slide into its Space
        box.set_conversation({"title": "Pedro", "lang": "ES", "lines": [("tr", "it works", "21:04")]})
        box.set_place(bridge.WindowPlace(True, 0.1, 0.1, 0.4, 0.6, "w:Pedro"))
        report["box_shown"] = wait(lambda: box.panel.visible(), 5)
        seen = set()
        for _ in range(40):
            seen.add(front())
            time.sleep(0.1)
        report["game_stayed_in_front"] = seen == {child.pid}
        report["app_took_the_front"] = os.getpid() in seen
        report["box_drawn"] = not box.dirty
        listed = Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionOnScreenOnly, Quartz.kCGNullWindowID) or []
        number = int(box.panel.panel.windowNumber())
        report["box_on_the_games_screen"] = any(int(w.get(Quartz.kCGWindowNumber, 0)) == number for w in listed)
        subprocess.run(["screencapture", "-x", "mac-box-check.png"], check=False)
        window.show()              # the control: this is what 1.4.3 did
        report["control_takes_the_front"] = wait(lambda: front() == os.getpid(), 5)
        report["ok"] = all(report[k] for k in (
            "game_in_front_first", "box_shown", "game_stayed_in_front", "box_drawn", "box_on_the_games_screen"))

    def run():
        try:
            check()
        except Exception as exc:
            report["error"] = repr(exc)
        child.kill()
        print("BOXCHECK", json.dumps(report), flush=True)
        os._exit(0 if report.get("ok") else 1)

    webview.start(run)


if __name__ == "__main__":
    game() if "--game" in sys.argv else main()
