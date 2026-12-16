def test_import_huggingface_hub():
    import huggingface_hub
    from huggingface_hub import hf_hub_download  # noqa: F401

    assert huggingface_hub.__version__
