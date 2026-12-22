import grobx
import pytest

GF7 = "x,y\n7\nx^2+y,\nx*y-1\n"
QQ3 = "x,y,z\n0\nx+y+z,\nx*y+y*z+z*x,\nx*y*z-1\n"


def test_version():
    assert isinstance(grobx.__version__, str)
    assert grobx.__version__


def test_groebner_over_gf7():
    r = grobx.groebner(GF7)
    assert r.basis == "[y^2+x,\nx*y+6,\nx^2+y]:\n"
    assert r.cofactors is None
    assert r.report is None
    assert isinstance(r.seed, int)


def test_groebner_over_qq():
    r = grobx.groebner(QQ3)
    assert r.basis == "[x+y+z,\ny^2+y*z+z^2,\nz^3-1]:\n"


def test_cofactors_and_checker():
    r = grobx.groebner(GF7, cofactors=True, checker=0, seed=1)
    assert r.cofactors is not None
    assert r.seed == 1


def test_single_thread_and_default():
    assert grobx.groebner(GF7, threads=1).basis == grobx.groebner(GF7, threads=0).basis


def test_report_and_deadline():
    r = grobx.groebner(GF7, report=True, deadline=60_000)
    assert r.basis == "[y^2+x,\nx*y+6,\nx^2+y]:\n"
    assert r.report is not None


def test_invalid_order():
    with pytest.raises(grobx.Invalid):
        grobx.groebner(GF7, order="not-an-order")
