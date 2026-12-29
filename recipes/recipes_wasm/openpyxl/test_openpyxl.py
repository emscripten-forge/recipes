import io

import openpyxl


def test_roundtrip():
    book = openpyxl.Workbook()
    book.active["A1"] = "hi"
    book.active["B1"] = 42
    buffer = io.BytesIO()
    book.save(buffer)
    sheet = openpyxl.load_workbook(buffer).active
    assert (sheet["A1"].value, sheet["B1"].value) == ("hi", 42)
