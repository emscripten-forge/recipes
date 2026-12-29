def test_import():
    import pyegui

    assert hasattr(pyegui, "run_native")
    assert hasattr(pyegui, "heading")
    assert hasattr(pyegui, "text_edit_singleline")


def test_state_objects():
    from pyegui import Bool, Float, Int, Str

    name = Str("World")
    count = Int(1)
    ratio = Float(0.5)
    flag = Bool(False)

    assert name.value == "World"
    name.value = "pyegui"
    assert name.value == "pyegui"
    assert count.value == 1
    assert ratio.value == 0.5
    assert flag.value is False


def test_widgets_need_an_update_frame():
    import pyegui

    try:
        pyegui.heading("outside a frame")
    except RuntimeError:
        pass
    else:
        raise AssertionError("heading() outside update_func should raise")
