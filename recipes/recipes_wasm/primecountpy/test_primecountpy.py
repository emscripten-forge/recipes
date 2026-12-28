import pytest

from primecountpy import nth_prime, phi, prime_pi, prime_pi_128


def test_prime_pi():
    assert prime_pi(1000) == 168
    assert prime_pi(10**6) == 78498


def test_prime_pi_above_32_bit():
    assert prime_pi(10**10) == 455052511
    # the result does not fit into 32 bits either
    assert prime_pi(10**12) == 37607912018


def test_prime_pi_128():
    assert prime_pi_128(1000) == 168
    assert prime_pi_128(10**10) == 455052511
    assert prime_pi_128(10**12) == 37607912018


def test_nth_prime():
    assert nth_prime(168) == 997
    assert nth_prime(78498) == 999983
    # above 2^32
    assert nth_prime(455052511) == 9999999967
    with pytest.raises(ValueError):
        nth_prime(0)


def test_phi():
    assert phi(1000, 3) == 266
    assert phi(2**30, 100) == 95446716
    # 10**10 // 2, minus the odd multiples of 3
    assert phi(10**10, 2) == 3333333333
