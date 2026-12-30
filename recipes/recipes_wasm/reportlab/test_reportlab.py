import io

from reportlab.pdfgen import canvas


def test_pdf():
    buffer = io.BytesIO()
    pdf = canvas.Canvas(buffer)
    pdf.drawString(72, 72, "hello")
    pdf.showPage()
    pdf.save()
    assert buffer.getvalue().startswith(b"%PDF-")
