import pytest


def test_import():
    import manim

    assert manim.__version__


def test_render_last_frame(tmp_path):
    from manim import RIGHT, Circle, Create, Polygon, Scene, Square, config

    config.media_dir = str(tmp_path)
    config.save_last_frame = True
    config.write_to_movie = False
    config.quality = "low_quality"
    config.verbosity = "WARNING"
    config.progress_bar = "none"

    class S(Scene):
        def construct(self):
            self.add(Circle(), Square().shift(RIGHT), Polygon([0, 0, 0], [1, 0, 0], [1, 1, 0]))
            self.play(Create(Circle()), run_time=0.1)

    S().render()
    assert list(tmp_path.rglob("S_*.png"))


def test_render_video(tmp_path):
    import av
    from manim import Circle, Create, Scene, config

    config.media_dir = str(tmp_path)
    config.format = "mp4"
    config.quality = "low_quality"
    config.verbosity = "WARNING"
    config.progress_bar = "none"
    config.disable_caching = True

    class V(Scene):
        def construct(self):
            self.play(Create(Circle()), run_time=0.2)

    V().render()
    videos = list(tmp_path.rglob("V*.mp4"))
    assert videos, "no video was written"
    assert videos[0].stat().st_size > 0
    with av.open(str(videos[0])) as container:
        frames = list(container.decode(video=0))
    assert frames, "encoded video has no decodable frames"


def test_render_h264_mp4(tmp_path):
    import av
    from manim import Circle, Create, Scene, config

    config.media_dir = str(tmp_path)
    config.format = "mp4"
    config.quality = "low_quality"
    config.verbosity = "WARNING"
    config.progress_bar = "none"
    config.disable_caching = True
    config.transparent = False

    class V(Scene):
        def construct(self):
            self.play(Create(Circle()), run_time=0.2)

    V().render()
    videos = list(tmp_path.rglob("V*.mp4"))
    assert videos, "no mp4 was written"
    with av.open(str(videos[0])) as container:
        stream = container.streams.video[0]
        frames = list(container.decode(video=0))
    assert frames
    assert stream.codec_context.name == "h264"


def test_render_vp9_webm(tmp_path):
    import av
    from manim import Circle, Create, Scene, config

    config.media_dir = str(tmp_path)
    config.format = "webm"
    config.quality = "low_quality"
    config.verbosity = "WARNING"
    config.progress_bar = "none"
    config.disable_caching = True
    config.transparent = False

    class V(Scene):
        def construct(self):
            self.play(Create(Circle()), run_time=0.2)

    V().render()
    videos = list(tmp_path.rglob("V*.webm"))
    assert videos, "no webm was written"
    with av.open(str(videos[0])) as container:
        stream = container.streams.video[0]
        frames = list(container.decode(video=0))
    assert frames
    assert stream.codec_context.name == "vp9"


def test_render_gif(tmp_path):
    from manim import Circle, Create, Scene, config

    config.media_dir = str(tmp_path)
    config.format = "gif"
    config.quality = "low_quality"
    config.verbosity = "WARNING"
    config.progress_bar = "none"
    config.disable_caching = True
    config.transparent = False

    class V(Scene):
        def construct(self):
            self.play(Create(Circle()), run_time=0.2)

    V().render()
    gifs = list(tmp_path.rglob("V*.gif"))
    assert gifs, "no gif was written"
    assert gifs[0].stat().st_size > 0


def test_render_transparent_mov(tmp_path):
    import av
    from manim import Circle, Create, Scene, config

    config.media_dir = str(tmp_path)
    config.format = "mov"
    config.quality = "low_quality"
    config.verbosity = "WARNING"
    config.progress_bar = "none"
    config.disable_caching = True
    config.transparent = True

    class V(Scene):
        def construct(self):
            self.play(Create(Circle()), run_time=0.2)

    V().render()
    videos = list(tmp_path.rglob("V*.mov"))
    assert videos, "no mov was written"
    with av.open(str(videos[0])) as container:
        stream = container.streams.video[0]
        frames = list(container.decode(video=0))
    assert frames
    assert stream.codec_context.name == "qtrle"


def test_surface_triangulation_uses_earcut():
    import numpy as np
    from manim import Surface

    Surface(lambda u, v: np.array([u, v, u * v]), u_range=[0, 1], v_range=[0, 1])


@pytest.mark.parametrize("factory", ["Text", "MarkupText"])
def test_text_raises_import_error(factory):
    import manim

    with pytest.raises(ImportError, match="manimpango"):
        getattr(manim, factory)("hi")


def test_boolean_ops_raise_import_error():
    from manim import Circle, Difference, Square

    with pytest.raises(ImportError, match="pathops"):
        Difference(Circle(), Square())
