def _square(x0, y0, x1, y1):
    from pathops import Path

    path = Path()
    pen = path.getPen()
    pen.moveTo((x0, y0))
    pen.lineTo((x1, y0))
    pen.lineTo((x1, y1))
    pen.lineTo((x0, y1))
    pen.closePath()
    return path


def test_union_of_two_overlapping_squares():
    from pathops import PathOp, op

    # two 10x10 squares overlapping in a 5x5 corner
    result = op(_square(0, 0, 10, 10), _square(5, 5, 15, 15), PathOp.UNION)

    # union area is 100 + 100 - 25
    assert abs(result.area - 175.0) < 1e-3
    assert result.bounds == (0.0, 0.0, 15.0, 15.0)

    # one closed contour tracing the L-shaped outline: 8 line segments with
    # the two inner corners at (10, 5) and (5, 10)
    segments = list(result.segments)
    points = [pt for verb, pts in segments for pt in pts if pt is not None]
    assert segments[0][0] == "moveTo"
    assert segments[-1][0] == "closePath"
    assert len([s for s in segments if s[0] == "lineTo"]) == 7
    assert (10.0, 5.0) in points
    assert (5.0, 10.0) in points
    # the hole-free union has a single contour
    assert len(list(result.contours)) == 1
