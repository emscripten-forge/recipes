def test_asyncpg_native_modules():
    # Smoke test: the Cython-compiled extension modules must import.
    # The end-to-end tests need a live PostgreSQL server and are not run here.
    from asyncpg.pgproto import pgproto
    from asyncpg.protocol import protocol, record

    assert pgproto is not None
    assert protocol is not None
    assert record is not None


def test_scram_pbkdf2_fallback(monkeypatch):
    import hashlib
    import pytest

    from asyncpg.protocol.protocol import SCRAMAuthentication

    monkeypatch.delattr(hashlib, "pbkdf2_hmac", raising=False)
    scram = SCRAMAuthentication(b"SCRAM-SHA-256")
    vectors = {
        1: "120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b",
        2: "ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43",
    }
    for iterations, expected in vectors.items():
        result = scram._generate_salted_password("password", b"c2FsdA==", iterations)
        assert result.hex() == expected

    for iterations in (0, -1):
        with pytest.raises(ValueError, match="iteration value must be greater than 0"):
            scram._generate_salted_password("password", b"c2FsdA==", iterations)
