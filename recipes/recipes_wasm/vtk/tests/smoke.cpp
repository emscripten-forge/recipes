#include <vtkConeSource.h>
#include <vtkNew.h>
#include <vtkPolyData.h>
#include <vtkSMPTools.h>
#include <vtkXMLPolyDataReader.h>
#include <vtkXMLPolyDataWriter.h>
#include <cstring>

int main()
{
  if (std::strcmp(vtkSMPTools::GetBackend(), "Sequential") != 0 ||
      vtkSMPTools::SetBackend("STDThread"))
    return 1;

  vtkNew<vtkConeSource> cone;
  cone->SetResolution(12);
  cone->Update();
  vtkPolyData* output = cone->GetOutput();
  const auto points = output->GetNumberOfPoints();
  const auto cells = output->GetNumberOfCells();
  if (points == 0 || cells == 0)
    return 1;

  vtkNew<vtkXMLPolyDataWriter> writer;
  writer->SetFileName("cone.vtp");
  writer->SetInputData(output);
  if (writer->Write() != 1)
    return 1;

  vtkNew<vtkXMLPolyDataReader> reader;
  reader->SetFileName("cone.vtp");
  reader->Update();
  return reader->GetOutput()->GetNumberOfPoints() == points &&
      reader->GetOutput()->GetNumberOfCells() == cells ? 0 : 1;
}
