import pytest


def test_import_passagemath_bliss():
    import passagemath_bliss


def test_bliss_canonical_form():
    from sage.graphs.bliss import canonical_form
    from passagemath_graphs import graphs

    G = graphs.PetersenGraph()
    assert (G.order(), G.size()) == (10, 15)
    assert canonical_form(G) == canonical_form(graphs.GeneralizedPetersenGraph(5, 2))
    H = canonical_form(G, return_graph=True)
    assert (H.order(), H.size()) == (10, 15)
