def test_import():
    import skrf
    assert skrf.__version__


def test_network_ops():
    import numpy as np
    import skrf as rf

    freq = rf.Frequency(1, 10, 10, "ghz")
    line = rf.media.DefinedGammaZ0(freq).line(10, "deg", z0=50)
    assert line.s.shape == (10, 2, 2)
    # matched lossless line: |S21| == 1, S11 == 0
    assert np.allclose(abs(line.s[:, 1, 0]), 1)
    assert np.allclose(line.s[:, 0, 0], 0, atol=1e-12)
    cascaded = line ** line
    assert np.allclose(cascaded.s, rf.media.DefinedGammaZ0(freq).line(20, "deg", z0=50).s)
