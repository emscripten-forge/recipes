TREFOIL = '1 6 0 1  1 -1  2 1  0 -1  1 1  2 -1 0 1 1 1 2 1'


def test_import_passagemath_homfly():
    import passagemath_homfly


def test_homfly_polynomial_string():
    from sage.libs.homfly import homfly_polynomial_string

    assert homfly_polynomial_string(TREFOIL) == ' - L^-4 - 2L^-2 + M^2L^-2'


def test_homfly_polynomial_dict():
    from sage.libs.homfly import homfly_polynomial_dict

    assert homfly_polynomial_dict(TREFOIL) == {(-4, 0): -1, (-2, 0): -2, (-2, 2): 1}
