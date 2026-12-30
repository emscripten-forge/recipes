import pytest


def test_import_passagemath_brial():
    import passagemath_brial


def test_boolean_polynomial_arithmetic():
    from passagemath_brial import BooleanPolynomialRing

    R = BooleanPolynomialRing(3, "x,y,z")
    x, y, z = R.gens()
    assert x * y == R("x*y")
    assert x + y == R("x + y")
    assert x + y + z == R("x + y + z")
    p = x * y + x * z + y * z
    assert p == R("x*y + x*z + y*z")
    assert x * p == R("x*y*z + x*y + x*z")
    assert x * (y + z) == R("x*y + x*z")
    assert sorted(str(m) for m in p.monomials()) == ["x*y", "x*z", "y*z"]


def test_groebner_basis():
    from passagemath_brial import BooleanPolynomialRing

    R = BooleanPolynomialRing(3, "x,y,z")
    x, y, z = R.gens()
    I = R.ideal(x * y + z, y * z + x)
    assert I.groebner_basis() == [x + z, y * z + z]

    B = BooleanPolynomialRing(5, "a,b,c,d,e", order="lex")
    a, b, c, d, e = B.gens()
    J = B.ideal(
        a * b + c * d + 1,
        a * c * e + d * e,
        a * b * e + c * e,
        b * c + c * d * e + 1,
    )
    assert J.groebner_basis() == [a + d + 1, b + 1, c + 1, e]
