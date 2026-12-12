def test_engine_options():
    import f3d

    assert f3d.Engine.get_lib_info().version
    engine = f3d.Engine.create_none()
    engine.options["ui.axis"] = True
    engine.options["scene.animation.speed_factor"] = 2.5
    assert engine.options["ui.axis"] is True
    assert engine.options["scene.animation.speed_factor"] == 2.5
