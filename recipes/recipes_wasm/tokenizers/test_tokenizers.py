def test_import():
    import tokenizers  # noqa: F401
    from tokenizers import Tokenizer  # noqa: F401


def test_bpe_encode_decode():
    from tokenizers import Tokenizer, decoders, models, pre_tokenizers

    vocab = {
        "[UNK]": 0,
        "h": 1,
        "e": 2,
        "l": 3,
        "o": 4,
        "he": 5,
        "hel": 6,
        "hell": 7,
        "hello": 8,
        "w": 9,
        "a": 10,
        "s": 11,
        "m": 12,
        "wa": 13,
        "was": 14,
        "wasm": 15,
    }
    merges = [("h", "e"), ("he", "l"), ("hel", "l"), ("hell", "o"), ("w", "a"), ("wa", "s"), ("was", "m")]
    tok = Tokenizer(models.BPE(vocab=vocab, merges=merges, unk_token="[UNK]"))
    tok.pre_tokenizer = pre_tokenizers.Whitespace()
    tok.decoder = decoders.Fuse()

    compiled = tok.compile()
    enc = compiled.encode("hello wasm")
    assert enc.ids == [8, 15]
    assert compiled.decode(enc.ids) == "hellowasm"


def test_encode_batch_serial_default():
    from tokenizers import Tokenizer, models, pre_tokenizers

    vocab = {"[UNK]": 0, "hello": 1, "world": 2}
    tok = Tokenizer(models.WordLevel(vocab, unk_token="[UNK]"))
    tok.pre_tokenizer = pre_tokenizers.Whitespace()
    compiled = tok.compile()
    batch = compiled.encode_batch(["hello world", "world hello", "nope"])
    assert [e.ids for e in batch] == [[1, 2], [2, 1], [0]]


def test_long_input_with_threads_requested():
    # Past the 8 KiB parallel threshold, so the rayon pool path is exercised.
    from tokenizers import Tokenizer, get_max_threads, models, pre_tokenizers, set_max_threads

    vocab = {"[UNK]": 0, "hello": 1, "world": 2}
    tok = Tokenizer(models.WordLevel(vocab, unk_token="[UNK]"))
    tok.pre_tokenizer = pre_tokenizers.Whitespace()
    compiled = tok.compile()
    long_text = "hello world " * 1000

    serial = compiled.encode(long_text).ids
    set_max_threads(4)
    try:
        assert get_max_threads() == 4
        assert compiled.encode(long_text).ids == serial
    finally:
        set_max_threads(None)
    assert compiled.encode(long_text).ids == serial


def test_regex_split():
    from tokenizers import Regex, Tokenizer, models, pre_tokenizers

    vocab = {"a": 0, ",": 1, " ": 2, "b": 3, "!": 4, "[UNK]": 5}
    tok = Tokenizer(models.WordLevel(vocab, unk_token="[UNK]"))
    tok.pre_tokenizer = pre_tokenizers.Split(Regex(r"\w+|[^\w\s]+"), behavior="isolated")
    assert tok.compile().encode("a, b!").ids == [0, 1, 2, 3, 4]


def test_json_roundtrip():
    from tokenizers import Tokenizer, models

    tok = Tokenizer(models.WordLevel({"[UNK]": 0, "a": 1}, unk_token="[UNK]"))
    again = Tokenizer.from_str(tok.to_str()).compile()
    assert again.encode("a").ids == [1]
