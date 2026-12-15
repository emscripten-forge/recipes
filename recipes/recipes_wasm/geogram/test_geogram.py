import itertools

import numpy as np

import geogram as geo


def cube_tets():
    """Unit cube split into 6 positively oriented tetrahedra (no TetGen)."""
    vertices = np.array(
        [[(i >> 0) & 1, (i >> 1) & 1, (i >> 2) & 1] for i in range(8)], dtype=np.float64
    )
    tets = []
    for a, b, _ in itertools.permutations(range(3)):
        v1 = 1 << a
        v2 = v1 | (1 << b)
        tet = [0, v1, v2, 7]
        p = vertices[tet]
        if np.linalg.det(p[1:] - p[0]) < 0:
            tet[1], tet[2] = tet[2], tet[1]
        tets.append(tet)
    return vertices, np.array(tets, dtype=np.uint32)


def area_2d(voronoi):
    p = voronoi.q[voronoi.t]
    e1, e2 = p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]
    return np.abs(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]).sum() / 2


def test_voronoi_2d():
    vertices, triangles = geo.shape.quad()
    seeds = np.random.default_rng(0).random((50, 2))
    voronoi = geo.Voronoi(seeds, domain_vertices=vertices, domain_simplices=triangles)

    assert voronoi.q.shape[1] == 2
    assert voronoi.t.shape[1] == 3
    assert voronoi.tadj.shape == voronoi.t.shape
    assert set(np.unique(voronoi.tseed)) == set(range(50))
    # the cells tile the unit square
    assert abs(area_2d(voronoi) - 1.0) < 1e-9


def test_laguerre_2d():
    vertices, triangles = geo.shape.quad()
    seeds = np.random.default_rng(1).random((20, 2))
    weights = np.ones(20)
    weights[2] = 1.01
    laguerre = geo.Voronoi(seeds, weights, domain_vertices=vertices, domain_simplices=triangles)
    assert laguerre.t.shape[0] > 0
    assert laguerre.tseed.shape[0] == laguerre.t.shape[0]


def test_voronoi_3d():
    vertices, tets = cube_tets()
    seeds = np.random.default_rng(2).random((30, 3))
    voronoi = geo.Voronoi(seeds, domain_vertices=vertices, domain_simplices=tets)
    assert voronoi.q.shape[1] == 3
    assert voronoi.t.shape[1] == 4
    assert set(np.unique(voronoi.tseed)) == set(range(30))
    # each tetrahedron fans from its seed to a triangle on the cell border;
    # the signed volumes add up to the volume of the cube
    p = voronoi.q[voronoi.t]
    assert np.allclose(p[:, 0], seeds[voronoi.tseed])
    volume = np.linalg.det(p[:, 1:] - p[:, :1]).sum() / 6
    assert abs(volume - 1.0) < 1e-9
