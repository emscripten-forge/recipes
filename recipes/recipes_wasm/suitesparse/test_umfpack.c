#include <math.h>
#include <stdio.h>
#include "suitesparse/umfpack.h"

int main(void)
{
    int n = 5;
    int Ap[] = {0, 2, 5, 9, 10, 12};
    int Ai[] = {0, 1, 0, 2, 4, 1, 2, 3, 4, 2, 1, 4};
    double Ax[] = {2., 3., 3., -1., 4., 4., -3., 1., 2., 2., 6., 1.};
    double b[] = {8., 45., -3., 3., 19.};
    double x[5];
    void *Symbolic, *Numeric;

    if (umfpack_di_symbolic(n, n, Ap, Ai, Ax, &Symbolic, NULL, NULL) != UMFPACK_OK) return 1;
    if (umfpack_di_numeric(Ap, Ai, Ax, Symbolic, &Numeric, NULL, NULL) != UMFPACK_OK) return 1;
    umfpack_di_free_symbolic(&Symbolic);
    if (umfpack_di_solve(UMFPACK_A, Ap, Ai, Ax, x, b, Numeric, NULL, NULL) != UMFPACK_OK) return 1;
    umfpack_di_free_numeric(&Numeric);

    for (int i = 0; i < n; i++) {
        printf("x[%d] = %g\n", i, x[i]);
        if (fabs(x[i] - (i + 1)) > 1e-12) return 1;
    }
    return 0;
}
