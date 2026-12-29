import doctest
import importlib

import pytest


def test_polyhedron_from_constraints():
    from ppl import C_Polyhedron, Constraint_System, Variable, point

    x, y = Variable(0), Variable(1)
    cs = Constraint_System()
    cs.insert(x >= 0)
    cs.insert(y >= 0)
    cs.insert(x + 2 * y <= 3)
    polyhedron = C_Polyhedron(cs)

    generators = polyhedron.minimized_generators()
    assert all(g.is_point() for g in generators)
    vertices = {
        tuple(c / g.divisor() for c in g.coefficients()) for g in generators
    }
    assert vertices == {(0, 0), (3, 0), (0, 1.5)}

    polyhedron.add_generator(point(5 * x))
    assert polyhedron.maximize(x + 0)["sup_n"] == 5


def test_mip_problem():
    from gmpy2 import mpq
    from ppl import MIP_Problem, Variable, Variables_Set

    x, y = Variable(0), Variable(1)
    problem = MIP_Problem()
    problem.add_space_dimensions_and_embed(2)
    problem.add_constraint(x >= 0)
    problem.add_constraint(y >= 0)
    problem.add_constraint(3 * x + 5 * y <= 10)
    problem.set_objective_function(x + y)
    assert problem.optimal_value() == mpq(10, 3)

    problem.add_to_integer_space_dimensions(
        Variables_Set(x, y)
    )
    assert problem.optimal_value() == 3


def test_cpp_exceptions():
    from ppl import C_Polyhedron, MIP_Problem, Variable, line, point

    x, y = Variable(0), Variable(1)
    for _ in range(3):
        # "except +ValueError" in Cython
        with pytest.raises(ValueError, match=r"PPL::line\(e\)"):
            line(0 * x)
        # thrown between sig_on() and sig_off() of cysignals
        with pytest.raises(ValueError, match=r"PPL::C_Polyhedron::add_constraint\(c\)"):
            C_Polyhedron(1).add_constraint(y >= 0)
        with pytest.raises(ValueError, match="PPL::MIP_Problem"):
            MIP_Problem(1).set_objective_function(y)
    # still usable afterwards
    assert C_Polyhedron(point(x)).space_dimension() == 1


@pytest.mark.parametrize(
    "name",
    [
        "ppl",
        "ppl.bit_arrays",
        "ppl.congruence",
        "ppl.constraint",
        "ppl.generator",
        "ppl.linear_algebra",
        "ppl.mip_problem",
        "ppl.polyhedron",
    ],
)
def test_upstream_doctests(name):
    finder = doctest.DocTestFinder()
    runner = doctest.DocTestRunner(
        optionflags=doctest.ELLIPSIS | doctest.NORMALIZE_WHITESPACE
    )
    for test in finder.find(importlib.import_module(name)):
        # these start a subprocess, which Emscripten does not support
        if "ascii_dump" not in test.name:
            runner.run(test)
    assert runner.tries > 0
    assert runner.failures == 0
