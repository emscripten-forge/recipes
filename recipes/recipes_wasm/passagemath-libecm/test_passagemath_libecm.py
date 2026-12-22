def test_import_passagemath_libecm():
    import passagemath_libecm


def test_ecmfactor():
    from sage.libs.libecm import ecmfactor

    found, factor, sigma = ecmfactor(2**128 + 1, 1000, sigma=227140902)
    assert found
    assert factor == 5704689200685129054721
    assert sigma == 227140902
