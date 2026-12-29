"""Animates a triangle with MSAA and a depth buffer on the canvas, checking pixels."""
import struct

import _webgpu_yield
import wgpu

W, H = 640, 480
SHADER = """
@group(0) @binding(0) var<uniform> green: f32;

@vertex
fn vs(@builtin(vertex_index) i: u32) -> @builtin(position) vec4f {
    var p = array<vec2f, 3>(vec2f(0.0, 0.8), vec2f(-0.8, -0.8), vec2f(0.8, -0.8));
    return vec4f(p[i], 0.5, 1.0);
}

@fragment
fn fs() -> @location(0) vec4f {
    return vec4f(1.0, green, 0.0, 1.0);
}
"""

adapter = wgpu.gpu.request_adapter_sync(power_preference="high-performance")
device = adapter.request_device_sync()
context = wgpu.gpu.get_canvas_context({"window": "#canvas"})
context.set_physical_size(W, H)
fmt = context.get_preferred_format(adapter)
context.configure(
    device=device,
    format=fmt,
    usage=wgpu.TextureUsage.RENDER_ATTACHMENT | wgpu.TextureUsage.COPY_SRC,
)

shader = device.create_shader_module(code=SHADER)
pipeline = device.create_render_pipeline(
    layout="auto",
    vertex={"module": shader},
    fragment={"module": shader, "targets": [{"format": fmt}]},
    depth_stencil={"format": "depth24plus", "depth_write_enabled": True, "depth_compare": "less"},
    multisample={"count": 4},
)
uniform = device.create_buffer(
    size=4, usage=wgpu.BufferUsage.UNIFORM | wgpu.BufferUsage.COPY_DST
)
bind_group = device.create_bind_group(
    layout=pipeline.get_bind_group_layout(0),
    entries=[{"binding": 0, "resource": {"buffer": uniform}}],
)
msaa, depth = (
    device.create_texture(
        size=(W, H, 1), format=f, sample_count=4, usage=wgpu.TextureUsage.RENDER_ATTACHMENT
    ).create_view()
    for f in (fmt, "depth24plus")
)

FRAMES = 30
for frame in range(FRAMES):
    green = frame / (FRAMES - 1)
    device.queue.write_buffer(uniform, 0, struct.pack("f", green))
    texture = context.get_current_texture()
    encoder = device.create_command_encoder()
    render_pass = encoder.begin_render_pass(
        color_attachments=[
            {
                "view": msaa,
                "resolve_target": texture.create_view(),
                "load_op": "clear",
                "store_op": "discard",
                "clear_value": (0, 0, 0, 1),
            }
        ],
        depth_stencil_attachment={
            "view": depth,
            "depth_clear_value": 1.0,
            "depth_load_op": "clear",
            "depth_store_op": "discard",
        },
    )
    render_pass.set_pipeline(pipeline)
    render_pass.set_bind_group(0, bind_group)
    render_pass.draw(3)
    render_pass.end()
    device.queue.submit([encoder.finish()])

    if frame in (0, FRAMES - 1):
        data = device.queue.read_texture(
            {"texture": texture}, {"bytes_per_row": W * 4}, (W, H, 1)
        ).cast("B")
        offset = (H // 2 * W + W // 2) * 4
        pixel = list(data[offset : offset + 4])
        if fmt.startswith("bgra"):
            pixel[0], pixel[2] = pixel[2], pixel[0]
        print("frame", frame, "center", pixel)
        assert pixel == [255, round(green * 255), 0, 255], pixel
    context.present()
    _webgpu_yield.sleep(1 / 60)
