import pytest


def test_import_passagemath_singular():
    import passagemath_singular


def test_singular_resources_and_functions():
    import os
    import passagemath_singular
    from sage.libs.singular.singular import get_resource
    assert get_resource('D') is not None
    assert get_resource('i') is not None
    search_path = get_resource('s')
    assert any(os.path.isfile(os.path.join(p, 'standard.lib'))
               for p in search_path.split(':'))

    from sage.libs.singular.function import singular_function
    module = singular_function("module")
    assert module is not None

    from sage.rings.rational_field import QQ
    from sage.rings.polynomial.polynomial_ring_constructor import PolynomialRing
    R = PolynomialRing(QQ, 'x,y')
    x, y = R.gens()
    I = R.ideal(x + y, x * y - y)
    assert len(I.groebner_basis()) == 2
