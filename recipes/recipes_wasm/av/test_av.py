import pytest


def test_av_import():
    import av

    assert av.__version__
    assert av.ffmpeg_version_info


def test_libaom_av1_encoder_available():
    import av

    codec = av.codec.Codec("libaom-av1", "w")
    assert codec.type == "video"
    assert av.format.ContainerFormat("mp4").is_output


def test_additional_encoders_available():
    import av

    expected = {
        "libx264": "video",
        "libvpx-vp9": "video",
        "libwebp": "video",
        "libwebp_anim": "video",
        "libopus": "audio",
        "libvorbis": "audio",
    }
    for name, kind in expected.items():
        codec = av.codec.Codec(name, "w")
        assert codec.type == kind, name
    assert av.format.ContainerFormat("webp").is_output
    assert av.format.ContainerFormat("matroska").is_output


def test_encode_and_decode_av1_mp4(tmp_path):
    import av
    import numpy as np

    from fractions import Fraction

    output = tmp_path / "av1.mp4"
    width, height, frames = 64, 64, 8
    with av.open(str(output), mode="w", format="mp4") as container:
        stream = container.add_stream(
            "libaom-av1",
            rate=10,
            options={"crf": "40", "cpu-used": "8"},
        )
        stream.width = width
        stream.height = height
        stream.pix_fmt = "yuv420p"
        for index in range(frames):
            pixels = np.zeros((height, width, 4), dtype=np.uint8)
            pixels[..., 3] = 255
            pixels[16:48, 8 + index * 4 : 24 + index * 4, 0] = 255
            frame = av.VideoFrame.from_ndarray(pixels, format="rgba")
            frame.pts = index
            frame.time_base = Fraction(1, 10)
            for packet in stream.encode(frame):
                container.mux(packet)
        for packet in stream.encode():
            container.mux(packet)

    assert output.stat().st_size > 0
    with av.open(str(output)) as container:
        decoded = list(container.decode(video=0))
        assert len(decoded) == frames
        assert decoded[0].width == width
        assert decoded[0].height == height


def _encode_test_video(output, codec, fmt, pix_fmt="yuv420p", options=None, width=64, height=64, frames=8):
    import av
    import numpy as np
    from fractions import Fraction

    with av.open(str(output), mode="w", format=fmt) as container:
        stream = container.add_stream(codec, rate=10, options=options or {})
        stream.width = width
        stream.height = height
        stream.pix_fmt = pix_fmt
        for index in range(frames):
            pixels = np.zeros((height, width, 4), dtype=np.uint8)
            pixels[..., 3] = 255
            pixels[16:48, 8 + index * 4 : 24 + index * 4, 0] = 255
            frame = av.VideoFrame.from_ndarray(pixels, format="rgba")
            frame.pts = index
            frame.time_base = Fraction(1, 10)
            for packet in stream.encode(frame):
                container.mux(packet)
        for packet in stream.encode():
            container.mux(packet)


def test_encode_h264_mp4(tmp_path):
    import av

    output = tmp_path / "h264.mp4"
    _encode_test_video(output, "libx264", "mp4", options={"preset": "ultrafast", "crf": "30"})
    assert output.stat().st_size > 0
    with av.open(str(output)) as container:
        decoded = list(container.decode(video=0))
    assert len(decoded) == 8
    assert decoded[0].width == 64 and decoded[0].height == 64


def test_encode_vp9_webm(tmp_path):
    import av

    output = tmp_path / "vp9.webm"
    _encode_test_video(output, "libvpx-vp9", "webm", options={"deadline": "realtime", "cpu-used": "8"})
    assert output.stat().st_size > 0
    with av.open(str(output)) as container:
        decoded = list(container.decode(video=0))
    assert len(decoded) == 8


def test_encode_webp_animation(tmp_path):
    import av

    output = tmp_path / "anim.webp"
    _encode_test_video(output, "libwebp_anim", "webp", pix_fmt="bgra")
    assert output.stat().st_size > 0
    with av.open(str(output)) as container:
        assert container.streams.video


@pytest.mark.parametrize(("codec", "fmt"), [("libopus", "ogg"), ("libvorbis", "ogg")])
def test_encode_audio(tmp_path, codec, fmt):
    import av
    import numpy as np
    from fractions import Fraction

    output = tmp_path / f"{codec}.{fmt}"
    sample_rate = 48000
    samples = 4800
    with av.open(str(output), mode="w", format=fmt) as container:
        stream = container.add_stream(codec, rate=sample_rate)
        stream.layout = "mono"
        t = np.arange(samples, dtype=np.float32)
        data = (0.25 * np.sin(2 * np.pi * 440 * t / sample_rate)).astype(np.float32)
        frame = av.AudioFrame.from_ndarray(data.reshape(1, -1), format="fltp", layout="mono")
        frame.sample_rate = sample_rate
        frame.pts = 0
        frame.time_base = Fraction(1, sample_rate)
        for packet in stream.encode(frame):
            container.mux(packet)
        for packet in stream.encode():
            container.mux(packet)
    assert output.stat().st_size > 0
    with av.open(str(output)) as container:
        decoded = list(container.decode(audio=0))
    assert decoded
