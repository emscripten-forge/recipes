import nh3


def test_clean():
    dirty = '<b onclick="alert(1)">hi</b><script>alert(2)</script>'
    assert nh3.clean(dirty) == "<b>hi</b>"
    assert nh3.clean_text("<i>") == "&lt;i&gt;"
