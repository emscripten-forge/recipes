#include <vtkBitArray.h>
#include <vtkCellData.h>
#include <vtkConeSource.h>
#include <vtkDataArray.h>
#include <vtkHyperTreeGrid.h>
#include <vtkHyperTreeGridEvaluateCoarse.h>
#include <vtkHyperTreeGridThreshold.h>
#include <vtkNew.h>
#include <vtkPolyData.h>
#include <vtkRandomHyperTreeGridSource.h>
#include <vtkSMPTools.h>
#include <vtkXMLPolyDataReader.h>
#include <vtkXMLPolyDataWriter.h>
#include <cstring>

int main()
{
  if (std::strcmp(vtkSMPTools::GetBackend(), "Sequential") != 0 ||
      vtkSMPTools::SetBackend("STDThread"))
    return 1;
  vtkNew<vtkRandomHyperTreeGridSource> source;
  source->SetDimensions(3, 3, 3);
  source->SetMaxDepth(2);
  source->SetSplitFraction(0.8);
  source->SetMaskedFraction(0.0);
  source->SetSeed(3);
  source->Update();
  auto* input = source->GetHyperTreeGridOutput();
  auto* depths = input->GetCellData()->GetArray("Depth");
  if (!depths || depths->GetNumberOfTuples() == 0)
    return 1;
  input->GetCellData()->SetScalars(depths);

  vtkNew<vtkHyperTreeGridEvaluateCoarse> evaluate;
  evaluate->SetInputConnection(source->GetOutputPort());
  evaluate->SetOperator(vtkHyperTreeGridEvaluateCoarse::OPERATOR_DON_T_CHANGE);
  evaluate->Update();
  auto* copied = evaluate->GetHyperTreeGridOutput()->GetCellData()->GetArray("Depth");
  if (!copied || copied->GetNumberOfTuples() != depths->GetNumberOfTuples())
    return 1;
  for (vtkIdType i = 0; i < depths->GetNumberOfTuples(); ++i)
    if (copied->GetTuple1(i) != depths->GetTuple1(i))
      return 1;

  vtkNew<vtkHyperTreeGridThreshold> threshold;
  threshold->SetInputConnection(source->GetOutputPort());
  threshold->SetMemoryStrategy(vtkHyperTreeGridThreshold::MaskInput);
  threshold->ThresholdBetween(100.0, 101.0);
  threshold->Update();
  auto* mask = threshold->GetHyperTreeGridOutput()->GetMask();
  if (!mask || mask->GetNumberOfTuples() != depths->GetNumberOfTuples())
    return 1;
  for (vtkIdType i = 0; i < depths->GetNumberOfTuples(); ++i)
    if (!mask->GetValue(i))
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
