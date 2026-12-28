#include <cassert>
#include <symengine/expression.h>

void test_symengine()
{
    using namespace SymEngine;
    Expression x("x");
    auto ex = pow(x + sqrt(Expression(2)), 6);
    assert(ex.subs({{x.get_basic(), integer(0)}}) == Expression(8));
}

test_symengine();
