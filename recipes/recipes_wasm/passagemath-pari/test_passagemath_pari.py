import pytest


def test_import_passagemath_pari():
    import passagemath_pari


def test_pari_string_conversion():
    from sage.libs.pari import pari
    assert str(pari('12')) == '12'
    assert str(pari('1+2')) == '3'
    assert int(pari('7^42')) == 7**42


def test_parity_conversion_to_sage():
    from sage.libs.pari import pari
    from sage.libs.pari.convert_sage import gen_to_sage
    assert gen_to_sage(pari('7^42')) == 7**42
