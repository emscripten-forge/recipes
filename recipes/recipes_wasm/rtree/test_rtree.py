def test_import():
    import rtree  # noqa: F401


def test_intersection():
    from rtree import index

    idx = index.Index()
    idx.insert(0, (0, 0, 1, 1))
    idx.insert(1, (5, 5, 6, 6))
    assert list(idx.intersection((0, 0, 2, 2))) == [0]
    assert list(idx.nearest((5.5, 5.5, 5.5, 5.5), 1)) == [1]


def test_objects_and_delete():
    from rtree import index

    idx = index.Index()
    idx.insert(0, (0, 0, 1, 1), obj=b"hello wasm64")
    assert list(idx.intersection((0, 0, 10, 10), objects="raw")) == [b"hello wasm64"]
    assert idx.count((0, 0, 10, 10)) == 1
    idx.delete(0, (0, 0, 1, 1))
    assert idx.count((0, 0, 10, 10)) == 0
