def test_import_all_modules():
    import Py4ti2int32
    import Py4ti2int64
    import Py4ti2gmp


def test_int32_groebner_and_minimize():
    from Py4ti2int32 import groebner, minimize

    lat = groebner(mat=[[3, 5, 7]])
    assert lat == [[-4, 1, 1], [-3, -1, 2], [-1, 2, -1]]
    assert minimize(lat=lat, cost=[[1, 1, 1]], zsol=[3, 6, 9],
                    sign=[1, 1, 1]) == [2, 1, 13]


def test_int64_zbasis_and_groebner():
    from Py4ti2int64 import groebner, zbasis

    assert zbasis("mat", [[2, 3]]) == [[3, -2]]
    assert groebner(mat=[[3, 5, 7]]) == [[-4, 1, 1], [-3, -1, 2], [-1, 2, -1]]


def test_gmp_big_integer_normalform():
    from Py4ti2gmp import normalform

    result = normalform(
        "mat", [[1, 1, 1, 1], [1, 5, 10, 25]],
        "cost", [[0, 1, 0, 1]],
        "gro", [[-5, 3, 4, -2], [-5, 6, 0, -1], [0, 3, -4, 1], [5, 0, -8, 3]],
        "feas", [[4, 1232534646456456456389274293472974242374234729743, 0, 3]],
    )
    assert result == [[
        684741470253586920216263496373874579096797072079, 2,
        547793176202869536173010797099099663277437657668, 1,
    ]]
