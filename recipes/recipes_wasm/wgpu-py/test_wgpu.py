import wgpu
import wgpu.backends


def test_import():
    assert wgpu.TextureUsage.RENDER_ATTACHMENT == 16
    assert wgpu.TextureFormat.rgba8unorm == "rgba8unorm"
