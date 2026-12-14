def test_import():
    import rtree  # noqa: F401


def test_intersection():
    from rtree import index

    idx = index.Index()
    idx.insert(0, (0, 0, 1, 1))
    idx.insert(1, (5, 5, 6, 6))
    assert list(idx.intersection((0, 0, 2, 2))) == [0]
    assert list(idx.nearest((5.5, 5.5, 5.5, 5.5), 1)) == [1]
