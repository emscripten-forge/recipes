import matplotlib

matplotlib.use("Agg")


def test_hello_world():
    # docs example HelloWorld: cantilever beam, QUAD9, plane-stress elasticity
    import matplotlib.pyplot as plt
    from EasyFEA import ElemType, Matplotlib, Models, Simulations
    from EasyFEA.Geoms import Domain

    L, h, F = 120, 13, -800
    mesh = Domain((0, 0), (L, h), h / 3).Mesh_2D([], ElemType.QUAD9, isOrganised=True)
    assert (mesh.Ne, mesh.Nn) == (84, 399)

    mat = Models.Elastic.Isotropic(2, 210000, 0.3, planeStress=True, thickness=h)
    simu = Simulations.Elastic(mesh, mat)
    simu.add_dirichlet(mesh.Nodes_Conditions(lambda x, y, z: x == 0), [0, 0], ["x", "y"])
    simu.add_surfLoad(mesh.Nodes_Conditions(lambda x, y, z: x == L), [F / h / h], ["y"])
    simu.Solve()

    # reference values from the native (linux-64) EasyFEA 8.1.0 run
    assert abs(simu.Result("uy").min() - -0.928200593903318) < 1e-9
    assert abs(simu.Result("Svm").max() - 166.78768467813978) < 1e-6

    Matplotlib.Plot_Mesh(simu, deformFactor=10)
    Matplotlib.Plot_BoundaryConditions(simu)
    Matplotlib.Plot(simu, "uy", plotMesh=True)
    Matplotlib.Plot(simu, "Svm", plotMesh=True, nColors=11)
    assert len(plt.get_fignums()) == 4
