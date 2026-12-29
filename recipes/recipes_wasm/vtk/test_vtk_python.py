def test_cone_xml_roundtrip(tmp_path):
    import vtk

    cone = vtk.vtkConeSource()
    cone.SetResolution(12)
    cone.Update()
    original = cone.GetOutput()
    assert original.GetNumberOfPoints() > 0
    assert original.GetNumberOfCells() > 0

    path = str(tmp_path / "cone.vtp")
    writer = vtk.vtkXMLPolyDataWriter()
    writer.SetFileName(path)
    writer.SetInputData(original)
    assert writer.Write() == 1

    reader = vtk.vtkXMLPolyDataReader()
    reader.SetFileName(path)
    reader.Update()
    result = reader.GetOutput()
    assert result.GetNumberOfPoints() == original.GetNumberOfPoints()
    assert result.GetNumberOfCells() == original.GetNumberOfCells()
