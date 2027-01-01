import struct

import resvg_py


def test_svg_to_bytes():
    svg = (
        '<svg xmlns="http://www.w3.org/2000/svg" width="4" height="3">'
        '<rect width="4" height="3" fill="red"/></svg>'
    )
    png = resvg_py.svg_to_bytes(svg_string=svg)
    assert png[:8] == b"\x89PNG\r\n\x1a\n"
    assert struct.unpack(">II", png[16:24]) == (4, 3)
