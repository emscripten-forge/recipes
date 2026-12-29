// Link the public F3D API the way a consumer does.
//
// This compiles and links against the packaged libf3d.a and its public headers.
// It never runs: instantiating an engine needs a VTK render window, which needs a
// browser canvas. A failure here means the package is missing an archive, a
// header, or a VTK dependency, not that the viewer is broken.
#include <f3d/engine.h>
#include <f3d/interactor.h>
#include <f3d/log.h>
#include <f3d/options.h>
#include <f3d/scene.h>

#include <optional>

int main()
{
  f3d::log::setUseColoring(false);
  f3d::engine::autoloadPlugins();

  std::optional<f3d::engine> viewer;
  viewer.emplace(f3d::engine::create());

  f3d::options& opts = viewer->getOptions();
  opts.render.grid.enable = true;
  opts.ui.axis = true;

  viewer->getScene().add("model.glb");
  viewer->getInteractor().start(1.0 / 60);

  viewer.reset();
  return 0;
}
