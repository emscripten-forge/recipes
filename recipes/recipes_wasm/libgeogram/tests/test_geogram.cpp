// Smoke test for geogram on emscripten: exact predicates, 2D/3D Delaunay,
// constrained 2D Delaunay, mesh geometry, CVT remeshing and mesh I/O.
#include <geogram/basic/common.h>
#include <geogram/basic/command_line.h>
#include <geogram/basic/command_line_args.h>
#include <geogram/basic/logger.h>
#include <geogram/basic/process.h>
#include <geogram/numerics/predicates.h>
#include <geogram/delaunay/delaunay.h>
#include <geogram/delaunay/CDT_2d.h>
#include <geogram/mesh/mesh.h>
#include <geogram/mesh/mesh_geometry.h>
#include <geogram/mesh/mesh_repair.h>
#include <geogram/mesh/mesh_remesh.h>
#include <geogram/mesh/mesh_io.h>

#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <vector>

#define CHECK(cond)                                                    \
    do {                                                               \
        if(!(cond)) {                                                  \
            std::fprintf(stderr, "FAILED: %s (line %d)\n", #cond, __LINE__); \
            std::exit(1);                                              \
        }                                                              \
    } while(0)

using namespace GEO;

// Unit cube [0,1]^3 as a triangulated surface (8 vertices, 12 triangles).
static void make_cube(Mesh& M) {
    M.clear();
    M.vertices.set_dimension(3);
    for(index_t i = 0; i < 8; ++i) {
        M.vertices.create_vertex(
            vec3(double(i & 1), double((i >> 1) & 1), double((i >> 2) & 1)).data()
        );
    }
    const index_t quads[6][4] = {
        {0, 2, 3, 1}, {4, 5, 7, 6}, {0, 1, 5, 4},
        {2, 6, 7, 3}, {0, 4, 6, 2}, {1, 3, 7, 5}
    };
    for(const auto& q : quads) {
        M.facets.create_triangle(q[0], q[1], q[2]);
        M.facets.create_triangle(q[0], q[2], q[3]);
    }
}

int main() {
    GEO::initialize(GEO::GEOGRAM_INSTALL_NONE);
    CmdLine::import_arg_group("standard");
    CmdLine::import_arg_group("algo");
    CmdLine::import_arg_group("remesh");
    Logger::instance()->set_quiet(true);

    std::printf("geogram cores: %u\n", unsigned(Process::number_of_cores()));

    // Exact predicates on a degenerate (coplanar) configuration
    {
        double a[3] = {0, 0, 0}, b[3] = {1, 0, 0}, c[3] = {0, 1, 0};
        double d[3] = {0.1, 0.1, 0}, e[3] = {0.1, 0.1, 1e-30};
        CHECK(PCK::orient_3d(a, b, c, d) == ZERO);
        CHECK(PCK::orient_3d(a, b, c, e) != ZERO);
        std::printf("predicates: ok\n");
    }

    // 3D Delaunay of random points
    {
        const index_t n = 2000;
        std::vector<double> pts(3 * n);
        std::srand(42);
        for(double& x : pts) {
            x = double(std::rand()) / double(RAND_MAX);
        }
        Delaunay_var delaunay = Delaunay::create(3, "BDEL");
        delaunay->set_vertices(n, pts.data());
        CHECK(delaunay->nb_vertices() == n);
        CHECK(delaunay->nb_cells() > n);
        std::printf("delaunay 3d: %u tets\n", unsigned(delaunay->nb_cells()));
    }

    // 2D Delaunay
    {
        const index_t n = 500;
        std::vector<double> pts(2 * n);
        for(double& x : pts) {
            x = double(std::rand()) / double(RAND_MAX);
        }
        Delaunay_var delaunay = Delaunay::create(2, "BDEL2d");
        delaunay->set_vertices(n, pts.data());
        CHECK(delaunay->nb_cells() > n);
        std::printf("delaunay 2d: %u triangles\n", unsigned(delaunay->nb_cells()));
    }

    // Constrained 2D Delaunay: square with a diagonal constraint
    {
        CDT2d cdt;
        cdt.create_enclosing_rectangle(0.0, 0.0, 1.0, 1.0);
        index_t v = cdt.insert(vec2(0.5, 0.25));
        cdt.insert_constraint(0, v);
        cdt.insert_constraint(v, 2);
        CHECK(cdt.nv() == 5);
        CHECK(cdt.nT() == 4);
        std::printf("cdt 2d: %u triangles\n", unsigned(cdt.nT()));
    }

    // Mesh geometry, CVT remeshing and I/O
    {
        Mesh cube;
        make_cube(cube);
        mesh_repair(cube);
        CHECK(std::fabs(Geom::mesh_area(cube) - 6.0) < 1e-12);
        CHECK(std::fabs(Geom::mesh_enclosed_volume(cube) - 1.0) < 1e-12);

        Mesh remeshed;
        remesh_smooth(cube, remeshed, 300);
        CHECK(remeshed.vertices.nb() > 250);
        CHECK(remeshed.facets.nb() > 400);
        double area = Geom::mesh_area(remeshed);
        CHECK(std::fabs(area - 6.0) < 0.3);
        std::printf(
            "remesh: %u vertices, %u facets, area %.3f\n",
            unsigned(remeshed.vertices.nb()), unsigned(remeshed.facets.nb()), area
        );

        CHECK(mesh_save(remeshed, "/tmp/cube.obj"));
        Mesh reloaded;
        CHECK(mesh_load("/tmp/cube.obj", reloaded));
        CHECK(reloaded.facets.nb() == remeshed.facets.nb());
        std::printf("mesh io: ok\n");
    }

    std::printf("all geogram tests passed\n");
    return 0;
}
