#include <stdint.h>
#include <mex.h>

/* flang stores type(c_ptr) in 8 bytes even on wasm32 */
void dynare_fortran_mexFunction(int nlhs, uint64_t *plhs, int nrhs, const uint64_t *prhs);

void
mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[])
{
  int nl = nlhs > 0 ? nlhs : 1;
  uint64_t lhs[nl];
  uint64_t rhs[nrhs > 0 ? nrhs : 1];
  for (int i = 0; i < nrhs; i++)
    rhs[i] = (uintptr_t) prhs[i];
  for (int i = 0; i < nl; i++)
    lhs[i] = 0;
  dynare_fortran_mexFunction(nlhs, lhs, nrhs, rhs);
  for (int i = 0; i < nl; i++)
    plhs[i] = (mxArray *) (uintptr_t) lhs[i];
}

/* Fortran cannot call variadic C functions portably */
void
dynare_mexErrMsgIdAndTxt(const char *id, const char *msg)
{
  mexErrMsgIdAndTxt(id, "%s", msg);
}

void
dynare_mexPrintf(const char *msg)
{
  mexPrintf("%s", msg);
}
