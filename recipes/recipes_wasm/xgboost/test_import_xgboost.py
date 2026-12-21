def test_import_xgboost():
    from importlib.metadata import version

    import xgboost

    assert xgboost.__version__ == version("xgboost")
