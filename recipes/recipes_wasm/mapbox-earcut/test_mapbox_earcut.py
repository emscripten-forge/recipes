import numpy as np


def test_triangulate_float32():
    import mapbox_earcut as earcut

    verts = np.array([[0, 0], [1, 0], [1, 1]], dtype=np.float32).reshape(-1, 2)
    result = earcut.triangulate_float32(verts, np.array([3]))
    assert result.dtype == np.uint32
    assert np.array_equal(result, np.array([1, 2, 0]))
