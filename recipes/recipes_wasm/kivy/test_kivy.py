"""Tests of the browser build, run with pytester (python in the browser)."""
import os

os.environ["KIVY_NO_ARGS"] = "1"
os.environ["KIVY_NO_CONFIG"] = "1"
os.environ["KIVY_NO_FILELOG"] = "1"


def has_canvas():
    """Kivy creates its window when kivy.core.window is imported: that needs
    a canvas, so the main thread (a worker has no document)."""
    import pyjs

    if not pyjs.js.Reflect.has(pyjs.js.globalThis, "document"):
        print("skip: no document (worker)")
        return False
    if not pyjs.js.document.getElementById("canvas"):
        canvas = pyjs.js.document.createElement("canvas")
        canvas.id = "canvas"
        pyjs.js.document.body.appendChild(canvas)
        pyjs.set_canvas(canvas)
    return True


def test_import():
    import kivy.setupconfig
    from kivy.utils import platform

    assert platform == "emscripten"
    assert kivy.setupconfig.USE_SDL3
    assert kivy.setupconfig.USE_OPENGL_ES2


def test_extensions():
    import kivy.graphics.cgl_backend.cgl_gl  # noqa: F401
    import kivy.core.audio_output.audio_sdl3  # noqa: F401

    if has_canvas():
        import kivy.core.window._window_sdl3  # noqa: F401
        import kivy.core.text._text_sdl3  # noqa: F401
        import kivy.core.image._img_sdl3  # noqa: F401


def test_window():
    if not has_canvas():
        return

    from kivy.base import EventLoop, runTouchApp, stopTouchApp
    from kivy.uix.boxlayout import BoxLayout
    from kivy.uix.button import Button
    from kivy.uix.image import Image
    from kivy.uix.label import Label

    root = BoxLayout()
    root.add_widget(Label(text="hello"))
    root.add_widget(Button(text="world"))
    root.add_widget(Image(source="data/logo/kivy-icon-64.png"))
    # embedded: the frames are driven by hand, no main loop
    runTouchApp(root, embedded=True)
    for _ in range(3):
        EventLoop.idle()
        EventLoop.window.mainloop()
    assert EventLoop.window.width > 0
    stopTouchApp()
