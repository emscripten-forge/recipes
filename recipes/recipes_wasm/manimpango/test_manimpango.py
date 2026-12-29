"""Render text to SVG with the bundled font and check it produced glyph paths.

The wasm build has no system fonts and fontconfig's default configuration
points at directories that do not exist in the browser, so we write a minimal
fonts.conf plus the bundled font (embedded by make_test_fontdata.py) ourselves.
"""
import base64
import os
import tempfile
from xml.parsers.expat import ParserCreate

import manimpango
from manimpango import MarkupUtils
from test_fontdata import FONTS

FONT_DIR = tempfile.mkdtemp()


def _setup_font():
    fonts_conf = os.path.join(FONT_DIR, "fonts.conf")
    with open(fonts_conf, "w") as f:
        f.write(
            "<?xml version='1.0'?>\n"
            "<fontconfig>\n"
            f"  <dir>{FONT_DIR}</dir>\n"
            "  <cachedir>/tmp/fontconfig-cache</cachedir>\n"
            "</fontconfig>\n"
        )
    os.environ["FONTCONFIG_FILE"] = fonts_conf
    os.environ["FONTCONFIG_PATH"] = FONT_DIR

    for name, data in FONTS.items():
        path = os.path.join(FONT_DIR, name)
        with open(path, "wb") as f:
            f.write(base64.b64decode(data))
        assert manimpango.register_font(path)
        return name.rsplit(".", 1)[0]


FONT_NAME = _setup_font()


def test_version():
    assert manimpango.__version__ is not None
    # pango_version() / cairo_version() return the version string, not a number
    assert manimpango.pango_version().startswith("1.")
    assert manimpango.cairo_version()[0].isdigit()


def test_text2svg_renders_glyph_paths():
    filename = os.path.join(FONT_DIR, "text.svg")
    assert not os.path.exists(filename)

    MarkupUtils.text2svg(
        "Hello",
        FONT_NAME,
        "NORMAL",
        "NORMAL",
        48,
        None,
        False,
        filename,
        0,
        0,
        400,
        100,
    )

    assert os.path.exists(filename)
    with open(filename, encoding="utf-8") as f:
        svg = f.read()

    # an empty/broken font setup produces a valid but path-less SVG. Cairo
    # emits one <path> per distinct glyph ("Hello" has H, e, l, o) plus a
    # <use> per character, so count both.
    assert "<svg" in svg
    assert svg.count("<path") >= 4, svg
    assert svg.count("<path") + svg.count("<use") >= 5, svg
    assert "<glyph" in svg or "<use" in svg

    with open(filename, "rb") as f:
        ParserCreate().ParseFile(f)


def test_list_fonts_sees_registered_font():
    # registration goes through the same fontconfig config the font map uses
    fonts = manimpango.list_fonts()
    assert fonts, "no fonts found at all"
    assert any("Bungee" in name for name in fonts), fonts[:20]


def test_text_like_text2svg_from_layout():
    """The Text-like path: a PangoLayout rendered through pangocairo."""
    filename = os.path.join(FONT_DIR, "layout.svg")
    MarkupUtils.text2svg(
        '<span foreground="red">He</span>llo',
        FONT_NAME,
        "NORMAL",
        "NORMAL",
        32,
        None,
        False,
        filename,
        0,
        0,
        300,
        80,
    )

    with open(filename, encoding="utf-8") as f:
        svg = f.read()

    assert "fill" in svg  # the markup colour survived into the cairo context
    assert svg.count("<use") >= 5, svg
