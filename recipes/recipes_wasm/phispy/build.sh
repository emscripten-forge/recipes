#!/usr/bin/env bash
set -e

${PYTHON} -m pip install ./bcbio-gff --no-build-isolation ${PIP_ARGS}
${PYTHON} -m pip install . ${PIP_ARGS}
