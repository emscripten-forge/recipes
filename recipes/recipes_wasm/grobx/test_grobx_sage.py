from importlib.util import find_spec
from pathlib import Path

from passagemath_categories import GF, PolynomialRing

import grobx_sage


def test_module_installed():
    spec = find_spec("grobx_sage")
    assert spec is not None
    assert spec.origin is not None
    source = Path(spec.origin).read_text(encoding="utf-8")
    compile(source, spec.origin, "exec")
    assert "def groebner_basis(" in source
    assert "from sage.rings.polynomial.pbori.pbori import BooleanPolynomialRing" not in source


def test_groebner_basis():
    R = PolynomialRing(GF(7), names=("x", "y"))
    x, y = R.gens()
    I = R.ideal([x**2 + y, x * y - 1])
    basis = grobx_sage.groebner_basis(I)
    assert list(basis) == [x**2 + y, x * y - 1, y**2 + x]
    assert basis.is_immutable()


def test_groebner_with_cofactors():
    R = PolynomialRing(GF(7), names=("x", "y"))
    x, y = R.gens()
    I = R.ideal([x**2 + y, x * y - 1])
    result = grobx_sage.groebner(I, cofactors=True)
    assert list(result.basis) == [x**2 + y, x * y - 1, y**2 + x]
    assert result.cofactors is not None
    assert len(result.cofactors) == len(result.basis)
    assert all(
        g == sum(c * f for c, f in zip(row, I.gens(), strict=True))
        for g, row in zip(result.basis, result.cofactors, strict=True)
    )
