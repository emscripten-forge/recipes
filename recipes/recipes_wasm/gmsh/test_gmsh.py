import gmsh


def test_occ_rectangle_quad9():
    # the path EasyFEA's Mesh_2D takes: OCC geometry, recombined order-2 quads
    gmsh.initialize()
    try:
        gmsh.option.setNumber("General.Terminal", 0)
        gmsh.model.add("rect")
        s = gmsh.model.occ.addRectangle(0, 0, 0, 120, 13)
        gmsh.model.occ.synchronize()
        gmsh.model.mesh.setTransfiniteSurface(s)
        for c in gmsh.model.getBoundary([(2, s)], oriented=False):
            gmsh.model.mesh.setTransfiniteCurve(c[1], 5)
        gmsh.model.mesh.setRecombine(2, s)
        gmsh.model.mesh.generate(2)
        gmsh.model.mesh.setOrder(2)
        types, tags, _ = gmsh.model.mesh.getElements(2)
        assert gmsh.model.mesh.getElementProperties(types[0])[0] == "Quadrilateral 9"
        assert len(tags[0]) == 16
        x0, y0, _, x1, y1, _ = gmsh.model.getBoundingBox(2, s)
        assert (round(x1 - x0), round(y1 - y0)) == (120, 13)
    finally:
        gmsh.finalize()


def test_occ_boolean():
    gmsh.initialize()
    try:
        gmsh.option.setNumber("General.Terminal", 0)
        box = gmsh.model.occ.addBox(0, 0, 0, 1, 1, 1)
        ball = gmsh.model.occ.addSphere(1, 1, 1, 0.5)
        gmsh.model.occ.cut([(3, box)], [(3, ball)])
        gmsh.model.occ.synchronize()
        assert len(gmsh.model.getEntities(3)) == 1
        mass = gmsh.model.occ.getMass(3, gmsh.model.getEntities(3)[0][1])
        assert abs(mass - (1 - 3.141592653589793 / 48)) < 1e-6
    finally:
        gmsh.finalize()
