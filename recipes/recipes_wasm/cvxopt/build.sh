#!/bin/bash
set -euxo pipefail

export CVXOPT_EMSCRIPTEN=1

# The emscripten_emscripten-wasm64 activation script sets CFLAGS="-m64".
# Because a non-empty CFLAGS environment variable replaces the Python
# sysconfig CFLAGS in setuptools' compiler configuration, the extension
# would otherwise be compiled without the Python build flags (notably
# -DPY_CALL_TRAMPOLINE and -O0).  Restore the target sysconfig flags.
if [ "${target_platform}" = "emscripten-wasm64" ]; then
    export CFLAGS="$("${PYTHON}" -c 'import sysconfig; print(sysconfig.get_config_var("CFLAGS"))')"
fi

# cvxopt's C sources call BLAS/LAPACK through the plain-C interface of
# f2cblaslapack.
export CVXOPT_BLAS_LIB_DIR="${PREFIX}/lib"
export CVXOPT_BLAS_LIB="f2cblas"
export CVXOPT_LAPACK_LIB="f2clapack"

export CVXOPT_BUILD_GSL=1
export CVXOPT_GSL_LIB_DIR="${PREFIX}/lib"
export CVXOPT_GSL_INC_DIR="${PREFIX}/include"

export CVXOPT_BUILD_FFTW=1
export CVXOPT_FFTW_LIB_DIR="${PREFIX}/lib"
export CVXOPT_FFTW_INC_DIR="${PREFIX}/include"

export CVXOPT_BUILD_GLPK=1
export CVXOPT_GLPK_LIB_DIR="${PREFIX}/lib"
export CVXOPT_GLPK_INC_DIR="${PREFIX}/include"

# DSDP is not available on emscripten-forge.
export CVXOPT_BUILD_DSDP=0

export CVXOPT_SUITESPARSE_LIB_DIR="${PREFIX}/lib"
export CVXOPT_SUITESPARSE_INC_DIR="${PREFIX}/include/suitesparse"

# The sdist ships no .git directory; setuptools_scm cannot determine the
# version from it.
export SETUPTOOLS_SCM_PRETEND_VERSION="${PKG_VERSION}"

${PYTHON} -m pip install . ${PIP_ARGS} --no-build-isolation
