/* Links against f2cblaslapack with no Fortran runtime and no hidden
 * CHARACTER length arguments, which is the whole point of this package. */

extern void dgemm_(const char *, const char *, const int *, const int *,
                   const int *, const double *, const double *, const int *,
                   const double *, const int *, const double *, double *,
                   const int *);
extern void dgetrf_(const int *, const int *, double *, const int *, int *, int *);
extern void dgetrs_(const char *, const int *, const int *, const double *,
                    const int *, const int *, double *, const int *, int *);
extern double dnrm2_(const int *, const double *, const int *);

#include <math.h>
#include <stdio.h>

static int check(const char *what, double got, double want)
{
  double err = fabs(got - want);
  printf("%s: got %.12g want %.12g (%s)\n", what, got, want, err < 1e-12 ? "ok" : "FAIL");
  return err < 1e-12;
}

int main(void)
{
  int ok = 1;

  /* BLAS: C = A*B with A = [[1,2],[3,4]], B = [[5,6],[7,8]] -> [[19,22],[43,50]] */
  {
    double a[4] = {1, 3, 2, 4}; /* column-major */
    double b[4] = {5, 7, 6, 8};
    double c[4] = {0, 0, 0, 0};
    double alpha = 1.0, beta = 0.0;
    int n = 2;
    dgemm_("N", "N", &n, &n, &n, &alpha, a, &n, b, &n, &beta, c, &n);
    ok &= check("dgemm C[0,0]", c[0], 19.0);
    ok &= check("dgemm C[1,0]", c[1], 43.0);
    ok &= check("dgemm C[0,1]", c[2], 22.0);
    ok &= check("dgemm C[1,1]", c[3], 50.0);
  }

  /* BLAS: ||[3,4]|| = 5 */
  {
    double v[2] = {3, 4};
    int n = 2, inc = 1;
    ok &= check("dnrm2", dnrm2_(&n, v, &inc), 5.0);
  }

  /* LAPACK: solve [[4,-1],[-1,4]] x = [1,1] -> x = [1/3, 1/3] */
  {
    double m[4] = {4, -1, -1, 4}; /* column-major */
    double rhs[2] = {1, 1};
    int n = 2, nrhs = 1, info = 0;
    int ipiv[2];
    dgetrf_(&n, &n, m, &n, ipiv, &info);
    if (info != 0) { printf("dgetrf info=%d FAIL\n", info); return 1; }
    dgetrs_("N", &n, &nrhs, m, &n, ipiv, rhs, &n, &info);
    if (info != 0) { printf("dgetrs info=%d FAIL\n", info); return 1; }
    ok &= check("dgetrs x[0]", rhs[0], 1.0 / 3.0);
    ok &= check("dgetrs x[1]", rhs[1], 1.0 / 3.0);
  }

  printf("%s\n", ok ? "f2cblaslapack ALL OK" : "f2cblaslapack FAILED");
  return ok ? 0 : 1;
}
