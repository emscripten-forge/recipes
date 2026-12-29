import struct

from metafile_render import render_metafile


def test_render_emf():
    rectangle = struct.pack("<II4i", 43, 24, 10, 10, 90, 90)
    eof = struct.pack("<5I", 14, 20, 0, 16, 20)
    size = 88 + len(rectangle) + len(eof)
    header = struct.pack(
        "<II4i4iIIIIHHIII2i2i",
        1, 88, 0, 0, 99, 99, 0, 0, 2646, 2646, 0x464D4520, 0x10000, size, 3, 1, 0, 0, 0, 0, 1000, 1000, 265, 265,
    )
    result = render_metafile(header + rectangle + eof, output_format="svg")
    assert b"<svg" in result.data
