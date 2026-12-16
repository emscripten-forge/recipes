def test_import():
    import tokenizers  # noqa: F401
    from tokenizers import Tokenizer  # noqa: F401


def test_bpe_train_encode_decode():
    from tokenizers import Tokenizer, models, pre_tokenizers, trainers

    tok = Tokenizer(models.BPE(unk_token="[UNK]"))
    tok.pre_tokenizer = pre_tokenizers.Whitespace()
    trainer = trainers.BpeTrainer(vocab_size=60, special_tokens=["[UNK]"], show_progress=False)
    tok.train_from_iterator(["hello world", "hello wasm world", "wasm is fun"] * 10, trainer)

    enc = tok.encode("hello wasm")
    assert enc.tokens
    assert tok.decode(enc.ids).replace(" ", "") == "hellowasm"


def test_encode_batch_serial_default():
    from tokenizers import Tokenizer, models, pre_tokenizers

    vocab = {"[UNK]": 0, "hello": 1, "world": 2}
    tok = Tokenizer(models.WordLevel(vocab, unk_token="[UNK]"))
    tok.pre_tokenizer = pre_tokenizers.Whitespace()
    batch = tok.encode_batch(["hello world", "world hello", "nope"])
    assert [e.ids for e in batch] == [[1, 2], [2, 1], [0]]


def test_regex_split_onig():
    # exercises the regex backend (onig, C code compiled with emcc)
    from tokenizers import Regex, pre_tokenizers

    pre = pre_tokenizers.Split(Regex(r"\w+|[^\w\s]+"), behavior="isolated")
    out = pre.pre_tokenize_str("a, b!")
    assert [t for t, _ in out] == ["a", ",", " ", "b", "!"]


def test_json_roundtrip():
    from tokenizers import Tokenizer, models

    tok = Tokenizer(models.WordLevel({"[UNK]": 0, "a": 1}, unk_token="[UNK]"))
    again = Tokenizer.from_str(tok.to_str())
    assert again.encode("a").ids == [1]
