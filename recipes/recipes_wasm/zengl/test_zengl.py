def test_import_zengl():
    import zengl

    assert hasattr(zengl, "context")


async def main():
    import zengl

    context = zengl.context()
    assert context is not None
