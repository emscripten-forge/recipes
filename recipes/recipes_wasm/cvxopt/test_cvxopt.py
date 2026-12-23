def test_imports():
    import cvxopt
    import cvxopt.amd
    import cvxopt.base
    import cvxopt.blas
    import cvxopt.cholmod
    import cvxopt.fftw
    import cvxopt.glpk
    import cvxopt.gsl
    import cvxopt.lapack
    import cvxopt.misc_solvers
    import cvxopt.umfpack

    assert cvxopt.__version__ == "1.3.3"


def test_matrix_protocols():
    from cvxopt import matrix, spmatrix

    A = matrix([1.0, 3.0, 2.0, 4.0], (2, 2))  # [[1, 2], [3, 4]]
    assert len(A) == 4
    assert A.size == (2, 2)
    assert list(A.T) == [1.0, 2.0, 3.0, 4.0]
    assert list(A.trans()) == [1.0, 2.0, 3.0, 4.0]
    assert list(A.real()) == list(A)
    P2 = A ** 2
    assert abs(P2[0] - 1.0) < 1e-12
    assert abs(P2[1] - 9.0) < 1e-12
    assert abs(P2[2] - 4.0) < 1e-12
    assert abs(P2[3] - 16.0) < 1e-12

    S = spmatrix([1.0, 2.0], [0, 1], [0, 1], (2, 2))
    assert S.size == (2, 2)
    assert list(S.real().V) == [1.0, 2.0]
    assert list(S.trans().I) == [0, 1]


def test_matrix_blas_lapack():
    from cvxopt import blas, lapack, matrix, mul

    a = matrix([1.0, 2.0, 3.0])
    b = matrix([3.0, -2.0, -1.0])
    assert list(mul(a, b)) == [3.0, -4.0, -3.0]
    assert abs(blas.dot(a, b) - (-4.0)) < 1e-12

    A = matrix([1.0, 3.0, 2.0, 4.0], (2, 2))  # [[1, 2], [3, 4]]
    B = matrix([5.0, 7.0, 6.0, 8.0], (2, 2))  # [[5, 6], [7, 8]]
    C = matrix(0.0, (2, 2))
    blas.gemm(A, B, C, alpha=1.0, beta=0.0)
    assert [round(v) for v in C] == [19.0, 43.0, 22.0, 50.0]

    M = matrix([4.0, 1.0, 1.0, 3.0], (2, 2))
    x = matrix([1.0, 2.0])
    lapack.gesv(M, x)
    assert abs(x[0] - 1.0 / 11.0) < 1e-12
    assert abs(x[1] - 7.0 / 11.0) < 1e-12


def test_solvers_lp():
    from cvxopt import matrix, solvers

    c = matrix([-4.0, -5.0])
    G = matrix([[2.0, 1.0, -1.0, 0.0], [1.0, 2.0, 0.0, -1.0]])
    h = matrix([3.0, 3.0, 0.0, 0.0])
    sol = solvers.lp(c, G, h)
    assert sol["status"] == "optimal"
    sol = solvers.lp(c, G, h, solver="glpk")
    assert sol["status"] == "optimal"


def test_glpk_lp_ilp():
    from cvxopt import glpk, matrix

    c = matrix([-4.0, -5.0])
    G = matrix([[2.0, 1.0, -1.0, 0.0], [1.0, 2.0, 0.0, -1.0]])
    h = matrix([3.0, 3.0, 0.0, 0.0])
    A = matrix([1.0, 1.0], (1, 2))
    b = matrix(1.0)

    sol = glpk.lp(c, G, h, A, b)
    assert sol[0] == "optimal"
    # x1 + x2 = 1 with x >= 0 and 4x1 + 5x2 maximal gives x = (0, 1)
    x = sol[1]
    assert abs(x[0]) < 1e-6
    assert abs(x[1] - 1.0) < 1e-6

    sol = glpk.ilp(c, G, h, A, b, {0, 1}, set())
    assert sol[0] == "optimal"


def test_solvers_qp():
    from cvxopt import matrix, solvers

    P = matrix([[2.0, 0.0], [0.0, 2.0]])
    q = matrix([-2.0, -4.0])
    # x1 + x2 <= 2, x1 >= 0, x2 >= 0
    G = matrix([1.0, -1.0, 0.0, 1.0, 0.0, -1.0], (3, 2))
    h = matrix([2.0, 0.0, 0.0])
    sol = solvers.qp(P, q, G, h)
    assert sol["status"] == "optimal"
    x = sol["x"]
    assert abs(x[0] - 0.5) < 1e-5
    assert abs(x[1] - 1.5) < 1e-5


def test_cholmod_umfpack_amd():
    from cvxopt import amd, cholmod, matrix, spmatrix, umfpack

    # [[4, 1], [1, 3]] in CSC format
    A = spmatrix([4.0, 1.0, 1.0, 3.0], [0, 1, 0, 1], [0, 0, 1, 1], (2, 2))

    p = amd.order(A)
    assert sorted(list(p)) == [0, 1]

    F = cholmod.symbolic(A)
    cholmod.numeric(A, F)
    x = matrix([1.0, 2.0])
    cholmod.solve(F, x)
    assert abs(x[0] - 1.0 / 11.0) < 1e-12
    assert abs(x[1] - 7.0 / 11.0) < 1e-12

    x = matrix([1.0, 2.0])
    umfpack.linsolve(A, x)
    assert abs(x[0] - 1.0 / 11.0) < 1e-12
    assert abs(x[1] - 7.0 / 11.0) < 1e-12


def test_gsl():
    from cvxopt import gsl

    gsl.setseed(123)
    assert gsl.getseed() == 123
    x = gsl.normal(3, 2)
    assert x.size[0] == 3 and x.size[1] == 2
    x = gsl.uniform(4, 3)
    assert x.size[0] == 4 and x.size[1] == 3


def test_fftw():
    from cvxopt import fftw, matrix

    X = matrix([1.0 + 0.0j, 2.0 + 0.0j], (2, 1), "z")
    fftw.dft(X)
    assert abs(X[0] - 3.0) < 1e-12
    assert abs(X[1] + 1.0) < 1e-12
    fftw.idft(X)
    assert abs(X[0] - 1.0) < 1e-12
    assert abs(X[1] - 2.0) < 1e-12
