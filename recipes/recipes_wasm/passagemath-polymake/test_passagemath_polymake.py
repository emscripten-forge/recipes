import pytest


def test_import_passagemath_polymake():
    import passagemath_polymake


def test_jupymake_execute():
    from JuPyMake import ExecuteCommand, InitializePolymake
    assert InitializePolymake() is True
    parsed, stdout, stderr, error = ExecuteCommand(
        r'print cube(3)->F_VECTOR, "\n";')
    assert parsed
    assert error == ""
    assert stdout.strip() == "8 12 6"


def test_polymake_interface():
    from sage.interfaces.polymake import polymake_jupymake
    assert polymake_jupymake.eval(
        r'print cube(3)->F_VECTOR, "\n";').strip() == "8 12 6"
