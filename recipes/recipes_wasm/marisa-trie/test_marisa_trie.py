def test_import():
    import marisa_trie


def test_trie():
    import marisa_trie

    t = marisa_trie.Trie(["a", "ab", "b"])
    assert "ab" in t
    assert "c" not in t
    assert sorted(t.keys("a")) == ["a", "ab"]
    assert t.restore_key(t["ab"]) == "ab"
