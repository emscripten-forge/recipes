import pytest


def test_import_and_ops_loaded():
    import torchvision
    from torchvision import extension

    assert torchvision.__version__.startswith("0.30")
    assert extension._has_ops()


def test_nms():
    import torch
    from torchvision.ops import nms

    boxes = torch.tensor([[0.0, 0.0, 10.0, 10.0], [1.0, 1.0, 11.0, 11.0], [50.0, 50.0, 60.0, 60.0]])
    scores = torch.tensor([0.9, 0.8, 0.7])
    keep = nms(boxes, scores, iou_threshold=0.5)
    assert keep.tolist() == [0, 2]


def test_roi_align():
    import torch
    from torchvision.ops import roi_align

    x = torch.arange(16, dtype=torch.float32).reshape(1, 1, 4, 4)
    rois = torch.tensor([[0.0, 0.0, 0.0, 3.0, 3.0]])
    out = roi_align(x, rois, output_size=(2, 2), spatial_scale=1.0, sampling_ratio=2, aligned=True)
    assert out.shape == (1, 1, 2, 2)
    assert torch.isfinite(out).all()


def test_box_ops():
    import torch
    from torchvision.ops import box_area, box_iou

    b = torch.tensor([[0.0, 0.0, 2.0, 3.0]])
    assert box_area(b).item() == 6.0
    assert box_iou(b, b).item() == pytest.approx(1.0)


def test_transforms_functional():
    import torch
    from torchvision.transforms import functional as F

    img = torch.rand(3, 32, 48)
    out = F.resize(img, [16, 24], antialias=True)
    assert out.shape == (3, 16, 24)
    norm = F.normalize(out, mean=[0.5] * 3, std=[0.5] * 3)
    assert norm.shape == out.shape


def test_resnet18_forward():
    import torch
    from torchvision.models import resnet18

    model = resnet18().eval()
    with torch.no_grad():
        out = model(torch.rand(1, 3, 64, 64))
    assert out.shape == (1, 1000)


def test_efficientnet_v2_s_builds():
    from torchvision.models import efficientnet_v2_s

    assert sum(p.numel() for p in efficientnet_v2_s().parameters()) > 1_000_000


def test_png_roundtrip():
    import torch
    from torchvision.io import decode_png, encode_png

    img = torch.randint(0, 255, (3, 16, 16), dtype=torch.uint8)
    out = decode_png(encode_png(img))
    assert torch.equal(img, out)


def test_jpeg_roundtrip():
    import torch
    from torchvision.io import decode_jpeg, encode_jpeg

    img = torch.full((3, 16, 16), 128, dtype=torch.uint8)
    out = decode_jpeg(encode_jpeg(img, quality=95))
    assert out.shape == img.shape
    assert (out.float() - img.float()).abs().mean() < 3


# 16x16 lossless WebP, solid (200, 100, 50)
WEBP_16X16 = b'RIFF\x1e\x00\x00\x00WEBPVP8L\x11\x00\x00\x00/\x0f\xc0\x03\x00\x07P\xb2"W\xa6\xff\x81\x88\xe8\x7f\x00\x00'


def test_webp_decode():
    import torch
    from torchvision.io import decode_webp

    out = decode_webp(torch.frombuffer(bytearray(WEBP_16X16), dtype=torch.uint8))
    assert out.shape == (3, 16, 16)
    assert out[:, 0, 0].tolist() == [200, 100, 50]
