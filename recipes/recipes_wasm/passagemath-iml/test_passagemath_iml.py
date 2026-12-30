import pytest


def test_import_passagemath_iml():
    import passagemath_iml


def test_invert_iml():
    from passagemath_modules import Matrix, ZZ
    A = Matrix(ZZ, [[1, 2, 3], [4, 5, 6], [7, 8, 10]])
    B, d = A._invert_iml()
    assert d == 3
    assert B == Matrix(ZZ, [[-2, -4, 3], [-2, 11, -6], [3, -6, 3]])
