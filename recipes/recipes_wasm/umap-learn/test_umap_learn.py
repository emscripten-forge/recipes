import ctypes

import numpy as np
import pytest


@pytest.fixture
def global_nrt():
    import numba  # noqa: F401

    # Numba's array runtime is only visible to JIT code when its extension was
    # loaded globally; pytester's eager-preload modes load it locally.
    # pynndescent runs JIT code at import time, so even `import umap` needs it.
    try:
        getattr(ctypes.CDLL(None), "NRT_adapt_ndarray_from_python")
    except AttributeError:
        pytest.skip("pytester eagerly preloaded Numba's NRT extension locally")


def test_fit_transform(global_nrt):
    import umap

    rng = np.random.default_rng(0)
    X = np.vstack([rng.normal(0, 1, (60, 5)), rng.normal(8, 1, (60, 5))])
    reducer = umap.UMAP(n_neighbors=8, n_epochs=50, random_state=0).fit(X)
    assert reducer.embedding_.shape == (120, 2)
    assert np.all(np.isfinite(reducer.embedding_))
    # the two well separated blobs stay separated in the embedding
    centers = reducer.embedding_[:60].mean(0), reducer.embedding_[60:].mean(0)
    assert np.linalg.norm(centers[0] - centers[1]) > 1.0
    assert reducer.transform(X[:10] + 0.01).shape == (10, 2)
