import re

import uuid_utils
from uuid_utils import (
    MAX,
    NAMESPACE_DNS,
    NIL,
    RFC_4122,
    UUID,
    uuid1,
    uuid3,
    uuid4,
    uuid5,
    uuid6,
    uuid7,
    uuid8,
)

UUID_RE = re.compile(
    r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
)


def test_version():
    assert isinstance(uuid_utils.__version__, str)
    assert uuid_utils.__version__ != ""


def test_uuid1():
    u = uuid1()
    assert u.version == 1
    assert u.variant == RFC_4122
    assert UUID_RE.match(str(u))


def test_uuid3_deterministic():
    a = uuid3(NAMESPACE_DNS, "example.com")
    b = uuid3(NAMESPACE_DNS, "example.com")
    assert a == b
    assert a.version == 3
    assert a.variant == RFC_4122
    # Well-known value from RFC 4122 appendix B style checks
    assert str(uuid3(NAMESPACE_DNS, "python.org")) == "6fa459ea-ee8a-3ca4-894e-db77e160355e"


def test_uuid4():
    seen = set()
    for _ in range(100):
        u = uuid4()
        assert u.version == 4
        assert u.variant == RFC_4122
        assert UUID_RE.match(str(u))
        seen.add(u)
    assert len(seen) == 100


def test_uuid5_deterministic():
    a = uuid5(NAMESPACE_DNS, "example.com")
    b = uuid5(NAMESPACE_DNS, "example.com")
    assert a == b
    assert a.version == 5
    assert a.variant == RFC_4122


def test_uuid6():
    u = uuid6()
    assert u.version == 6
    assert u.variant == RFC_4122


def test_uuid7_monotonic():
    values = [uuid7() for _ in range(100)]
    for u in values:
        assert u.version == 7
        assert u.variant == RFC_4122
    # uuid7 embeds a millisecond timestamp: values must be strictly increasing
    assert values == sorted(values)
    assert len(set(values)) == 100


def test_uuid8():
    # uuid-utils >= 1.0: uuid8() takes optional custom blocks, defaults to random
    u = uuid8()
    assert u.version == 8
    assert u.variant == RFC_4122
    assert UUID_RE.match(str(u))


def test_nil_and_max():
    assert str(NIL) == "00000000-0000-0000-0000-000000000000"
    assert NIL.version is None or NIL.int == 0
    assert str(MAX) == "ffffffff-ffff-ffff-ffff-ffffffffffff"
    assert MAX.int == 2**128 - 1


def test_uuid_roundtrip():
    u = uuid4()
    assert UUID(str(u)) == u
    assert UUID(int=u.int) == u
    assert UUID(bytes=u.bytes) == u
    assert UUID(hex=u.hex) == u
