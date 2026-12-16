```{post} 2026-12-16
:author: derthorsten
:category: python, pyjs
:image: 1
```

# Fun with Forge

```{image} ../../assets/blog_banner_fun_with_forge.png
:alt: Fun with Forge: Python in the browser, outside of JupyterLite
:class: banner dark-light
```

Hello and welcome to a new episode of *Fun with Forge*!

Most people meet emscripten-forge through [JupyterLite](https://jupyterlite.readthedocs.io/) or [notebook.link](https://notebook.link): a notebook opens in the browser, and the kernel and its packages come from our channel. These are excellent use cases, but they are not the only ones. Emscripten-forge is a conda channel of packages built for WebAssembly, and nothing in it is tied to notebooks.

This post is about Python **outside** of JupyterLite: in a plain web page, in a web worker, in a game, in a reinforcement learning demo that uses [pytorch](https://pytorch.org/). Most of the examples below can be started right here in the post.

```{raw} html
<style>
  .fwf-video, .fwf-frame { width: 100%; border: 1px solid #8884; border-radius: 6px; display: block; }
  .fwf-video { height: auto; margin: 1em 0; }
  .fwf-pair { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }
  .fwf-pair .fwf-video { margin: 0.5em 0; }
  .fwf-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 10px; margin: 1em 0; }
  .fwf-grid .fwf-video { margin: 0 0 0.2em; }
  .fwf-grid a { display: block; text-align: center; }
  @media (max-width: 600px) { .fwf-grid { grid-template-columns: 1fr 1fr; } }
  .fwf-run pre:focus { outline: 2px solid #5548d9; }
  .fwf-bar { margin: -0.5em 0 0.5em; display: flex; gap: 8px; align-items: center; }
  .fwf-bar button, .fwf-load { padding: 4px 14px; cursor: pointer; }
  .fwf-output { white-space: pre-wrap; min-height: 1.5em; }
  #fwf-canvas { max-width: 100%; border: 1px solid #8884; border-radius: 6px; background: #111; }
</style>
```

## Meet pyjs

To run Python in a browser, two things are needed: a Python interpreter compiled to WebAssembly and a bridge between Python and JavaScript. This bridge is called [pyjs](https://github.com/emscripten-forge/pyjs) and it enables Python code to reach the DOM, `fetch`, and create a canvas. It can also be used to call Python directly from JavaScript.

[Pyodide](https://pyodide.org) is the best known project doing this, and it comes with its own distribution of packages. pyjs is the same idea for the emscripten-forge cosmos:

- CPython 3.14 from emscripten-forge, with the standard library
- a Python ↔ JavaScript bridge whose API follows [PEP 818](https://peps.python.org/pep-0818/) and Pyodide's, so code written for Pyodide's FFI runs unchanged
- **wasm32 and wasm64**: with [memory64](./wasm64) Python can use more than 4 GB
- asyncio: `await` JavaScript promises from Python, and Python coroutines from JavaScript
- every package of [emscripten-forge](https://prefix.dev/channels/@emscripten-forge/6x) can be installed at runtime, with a real conda solver running in the browser

pyjs is also what runs under the hood of the Python kernel in JupyterLite, [xeus-python](https://github.com/jupyter-xeus/xeus-python). However, in the following demos we use pyjs directly.

## pyjs in a web page

There are two ways to add pyjs to a website: via a CDN, or via npm.

### From a CDN

pyjs is one npm package, [`@derthorsten/pyjs`](https://www.npmjs.com/package/@derthorsten/pyjs) (eventually it will move to the `@emscripten-forge` scope). It contains the runtime, Python and its standard library, and can be imported straight from [jsDelivr](https://www.jsdelivr.com/). This is a complete page, with no install and no build step:

```html
<!doctype html>
<html>
<body>
<script type="module">
  import { initializePyjsRuntime } from "https://cdn.jsdelivr.net/npm/@derthorsten/pyjs@7.0.0/dist/index.js";

  const pyjs = await initializePyjsRuntime();
  pyjs.runPython("print('hello from python')");
</script>
</body>
</html>
```

To see this in action, edit the code and press *Run* (or Ctrl+Enter): Python is downloaded on the first click, and stays for the other examples of this post.

```{code-block} python
:class: fwf-run

import sys

print(sys.version)
print("running on", sys.platform)

sum(i * i for i in range(10))
```

### From npm

In an application with a bundler (Vite, webpack, Rollup, esbuild, Parcel) one can use pyjs by installing it via npm:

```bash
npm install @derthorsten/pyjs
```

This allows running Python from JavaScript / TypeScript:

```js
import { initializePyjsRuntime } from "@derthorsten/pyjs";          // wasm32
// import { initializePyjsRuntime } from "@derthorsten/pyjs/wasm64"; // wasm64

const pyjs = await initializePyjsRuntime();

pyjs.runPython("x = 2\nx * 21");            // 42: the value of the last line
const math = pyjs.pyimport("math");         // a python module ...
console.log(math.sqrt(2));                  // ... used from JavaScript
math.destroy();
```

And also the other way around, i.e. running JavaScript from Python:

```python
import pyjs

pyjs.js.console.log("Hello from python")
pyjs.js.document.title = "set from python"
```

## Installing packages from emscripten-forge

Python alone is nice, but using packages makes it even more fun: numpy, scipy, pandas, matplotlib, scikit-learn, pytorch, and hundreds more. There are multiple ways to get them into a page.
Two high-level approaches are the following:

### Dynamically: solved in the browser

You can pass conda [MatchSpecs](https://docs.conda.io/projects/conda-build/en/stable/resources/package-spec.html#package-match-specifications) (e.g. `"numpy"`, `"scipy >=1.15"`) and they will be solved against the channels and installed at runtime. The solver is [mambajs](https://github.com/emscripten-forge/mambajs), loaded only when it is needed:

```js
const pyjs = await initializePyjsRuntime({ packages: ["numpy"] });

// later, e.g. when the user asks for it
await pyjs.installPackages(["scipy >=1.15"]);
```

By default the channels are emscripten-forge and, for pure Python packages, conda-forge. Other channels can be given with the `channels` option; the first one has the highest priority:

```js
const pyjs = await initializePyjsRuntime({
  packages: ["numpy"],
  channels: ["https://repo.prefix.dev/emscripten-forge/6x", "conda-forge"], // the default
});
```

Installing packages dynamically is more flexible because a REPL or a playground cannot know in advance what its users will import. The next example installs numpy this way before it runs:

```{code-block} python
:class: fwf-run fwf-needs-numpy

import numpy as np

a = np.random.default_rng(0).normal(size=(1000, 1000))
print("numpy", np.__version__)
print("largest singular value:", np.linalg.norm(a, 2))
```

### Statically: solved when the page is built

Solving an environment needs the repodata of the channels, which can be several MB on every visit, in addition to the solver itself. For a page with a fixed set of packages, the environment can be solved once at build time:

```bash
npx @derthorsten/pyjs lock numpy pandas -o pyjs-lock.json
```

```js
import lock from "./pyjs-lock.json" with { type: "json" };

const pyjs = await initializePyjsRuntime({ urls: lock.wasm32 });
```

The lock file lists the exact package URLs for each architecture. The browser downloads exactly these, and no solver is needed to run in the browser.

In both cases installed packages are kept in the browser's Cache Storage, together with Python's bytecode. A second visit does not download them again, and imports do not compile the sources again.

## Drawing on a canvas from Python

With the Python-JavaScript FFI, everything a page can do is available from Python. Here Python draws on a `<canvas>` of this post:

```{code-block} python
:class: fwf-run

import math
import pyjs

canvas = pyjs.js.document.getElementById("fwf-canvas")
ctx = canvas.getContext("2d")
ctx.clearRect(0, 0, canvas.width, canvas.height)

for i in range(400):
    angle = math.radians(i * 137.5)
    radius = 7 * math.sqrt(i)
    x = 320 + radius * math.cos(angle)
    y = 150 + radius * math.sin(angle)
    ctx.fillStyle = f"hsl({i * 0.9}, 85%, 60%)"
    ctx.beginPath()
    ctx.arc(x, y, 5, 0, 2 * math.pi)
    ctx.fill()
```

```{raw} html
<canvas id="fwf-canvas" width="640" height="300"></canvas>
```

For more than a few shapes, calling JavaScript for every one of them does not scale well. Thus the pyjs runtime comes with SDL3 and WebGL2, so libraries that draw with OpenGL work as they do on the desktop. The following examples all utilize OpenGL in the browser.

## Built with pyjs

### pyb2d3: Box2D

[pyb2d3](https://github.com/DerThorsten/pyb2d3) are Python bindings for [Box2D](https://box2d.org) v3, the 2D physics engine, with a numpy batch API to simulate thousands of bodies with a few calls.

```python
import pyb2d3 as b2d

world = b2d.World(gravity=(0, -10))
ground = world.create_static_body(position=(0, -1))
ground.create_shape(b2d.shape_def(), b2d.box(50, 1))

body = world.create_dynamic_body(position=(0, 4))
body.create_shape(b2d.shape_def(density=1), b2d.box(0.5, 0.5))

for _ in range(60):
    world.step(1 / 60, 4)
print(body.position)
```

Its [sandbox](https://derthorsten.github.io/pyb2d3/sandbox/) has about 140 interactive samples, including ports of Box2D's own sample browser. The sandbox comes with a code editor next to them, to change them while they run:

```{raw} html
<video class="fwf-video" autoplay loop muted playsinline controls
       poster="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/pyb2d3_sandbox_tour.jpg">
  <source src="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/pyb2d3_sandbox_tour.mp4" type="video/mp4">
</video>
<div class="fwf-pair">
<video class="fwf-video" autoplay loop muted playsinline
       poster="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/pyb2d3_theojansen.jpg">
  <source src="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/pyb2d3_theojansen.mp4" type="video/mp4">
</video>
<video class="fwf-video" autoplay loop muted playsinline
       poster="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/pyb2d3_batchdambreak.jpg">
  <source src="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/pyb2d3_batchdambreak.mp4" type="video/mp4">
</video>
</div>
<p><button class="fwf-load" data-src="https://derthorsten.github.io/pyb2d3/sandbox/?sample=Granular%2FHourglass" data-height="720">▶ Run the sandbox right here</button>
or <a href="https://derthorsten.github.io/pyb2d3/sandbox/?sample=Granular%2FHourglass" target="_blank" rel="noopener">open it in a new tab</a>.</p>
```

### praylib: raylib

[praylib](https://github.com/DerThorsten/praylib) are Python bindings for [raylib](https://www.raylib.com) v6 (with raygui, raymath and rlgl) that run natively and in the browser. A simple example could be:

```python
import praylib as pr

pr.init_window(800, 450, "hello praylib")


def frame(dt):
    pr.begin_drawing()
    pr.clear_background(pr.RAYWHITE)
    pr.draw_text("Hello praylib!", 190, 200, 20, pr.LIGHTGRAY)
    pr.end_drawing()


pr.set_main_loop_callback(frame)
```

The [playground](https://derthorsten.github.io/praylib/) contains all of raylib's examples ported to Python, and all of them can be edited in the page.

```{raw} html
<div class="fwf-pair">
<video class="fwf-video" autoplay loop muted playsinline
       poster="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/praylib_waving_cubes.jpg">
  <source src="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/praylib_waving_cubes.mp4" type="video/mp4">
</video>
<video class="fwf-video" autoplay loop muted playsinline
       poster="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/praylib_raymarching.jpg">
  <source src="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/praylib_raymarching.mp4" type="video/mp4">
</video>
</div>
<p><button class="fwf-load" data-src="https://derthorsten.github.io/praylib/?main=models_waving_cubes.py">▶ Run the playground right here</button>
or <a href="https://derthorsten.github.io/praylib/" target="_blank" rel="noopener">open it in a new tab</a>.</p>
```

With praylib and pyb2d3 one can implement a simple [Bridge Builder](https://derthorsten.github.io/praylib-pyb2d3-demo/) clone with only a few hundred lines: praylib draws it and handles the input, pyb2d3 does the physics. Build a bridge, then send a car, a truck and a tank over it and see if it breaks or not.

```{raw} html
<video class="fwf-video" autoplay loop muted playsinline controls
       poster="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/praylib_bridge_builder.jpg">
  <source src="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/praylib_bridge_builder.mp4" type="video/mp4">
</video>
<p><em>Bridge Builder: praylib and pyb2d3 in one Python file (<a href="https://github.com/DerThorsten/praylib-pyb2d3-demo">source</a>).</em></p>
<p><button class="fwf-load" data-src="https://derthorsten.github.io/praylib-pyb2d3-demo/">▶ Play it right here</button>
or <a href="https://derthorsten.github.io/praylib-pyb2d3-demo/" target="_blank" rel="noopener">open it in a new tab</a>.</p>
```

### Kivy

[Kivy](https://kivy.org) is a GUI framework for desktop and mobile apps, drawn with OpenGL. With the `kivy` package of emscripten-forge, a Kivy app is also a web page. The [kitchen sink demo](https://derthorsten.github.io/kivy-web-demo/) is ordinary Kivy code, nothing in it is specific to the browser: widgets, text input, a filtered list of 10000 rows, painting, a GLSL shader, drum pads with sound, and a Box2D tumbler full of Kivy logos (pyb2d3 again).
Note that this is currently a dev version (3.0.0.dev0), since version 3 of Kivy is not yet released.

```{figure} ../../assets/blog_fun_with_forge_kivy.png
:alt: The Kivy kitchen sink demo in the browser: a Box2D tumbler
:figclass: banner-figure

The Kivy kitchen sink in the browser ([source](https://github.com/DerThorsten/kivy-web-demo))
```

```{raw} html
<p><button class="fwf-load" data-src="https://derthorsten.github.io/kivy-web-demo/">▶ Run it right here</button>
or <a href="https://derthorsten.github.io/kivy-web-demo/" target="_blank" rel="noopener">open it in a new tab</a>.</p>
```

A second Kivy app looks at emscripten-forge itself: a [package browser](https://github.com/DerThorsten/kivy-web-demo-emscripten-forge) for the channel. When it starts, Python downloads the repodata of the channel, builds the dependency graph, finds clusters in it and lays it out with numpy. Then the noarch packages of conda-forge follow: all of them go into the list, and the ones that emscripten-forge needs go into the graph. A browser tab has no threads to hide this work in, so each step is a generator that runs for a few milliseconds per frame, and the app stays usable while the graph unfolds.

```{raw} html
<video class="fwf-video" autoplay loop muted playsinline
       poster="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/kivy_package_browser.jpg">
  <source src="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/kivy_package_browser.mp4" type="video/mp4">
</video>
<p><button class="fwf-load" data-src="https://derthorsten.github.io/kivy-web-demo-emscripten-forge/">▶ Run it right here</button>
or <a href="https://derthorsten.github.io/kivy-web-demo-emscripten-forge/" target="_blank" rel="noopener">open it in a new tab</a>.
An arrow points from a package to its dependencies; a double tap on a package opens its page.</p>
```

### pygame

emscripten-forge has [pygame-ce](https://pyga.me) too. A game loop that never returns would freeze a web page, so the only thing a game has to change is to hand its frame function to the browser:

```python
def frame(_=None):      # return False to end the game
    ...
    pygame.display.flip()


if sys.platform == "emscripten":
    import pyjs
    pyjs.set_main_loop_callback(frame)   # the browser calls it
else:
    while frame() is not False:          # natively: a loop
        pass
```

With that, the same `main.py` runs on the desktop and in the browser. Our [demo](https://github.com/DerThorsten/pygame-web-demo) is a python that does what this post is about: it consumes packages from emscripten-forge.

```{raw} html
<video class="fwf-video" autoplay loop muted playsinline
       poster="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/pygame_package_python.jpg">
  <source src="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/pygame_package_python.mp4" type="video/mp4">
</video>
<p><button class="fwf-load" data-src="https://derthorsten.github.io/pygame-web-demo/">▶ Play it right here</button>
or <a href="https://derthorsten.github.io/pygame-web-demo/" target="_blank" rel="noopener">open it in a new tab</a>.
It plays itself until you click; then the python follows your mouse. Do not bite yourself.</p>
```

## webgym: reinforcement learning in a tab

[webgym](https://derthorsten.github.io/webgym/) is where all of this comes together. It is a set of [Gymnasium](https://gymnasium.farama.org/)-like environments in a Box2D world: a cart balancing a pole, a lunar lander, walkers, a drone, a ragdoll with 11 motor joints. Agents learn by trial and error, and you watch them learn as it happens.

```{raw} html
<div class="fwf-pair">
<video class="fwf-video" autoplay loop muted playsinline
       poster="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/webgym_ragdoll_neat_fresh.jpg">
  <source src="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/webgym_ragdoll_neat_fresh.mp4" type="video/mp4">
</video>
<video class="fwf-video" autoplay loop muted playsinline
       poster="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/webgym_ragdoll_pretrained.jpg">
  <source src="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/webgym_ragdoll_pretrained.mp4" type="video/mp4">
</video>
</div>
<p><em>Left: the first tries of an untrained ragdoll. Right: a trained one.</em></p>
```

Everything runs on your machine, there is no server behind it:

- **The stack**: Python, numpy, pyb2d3 and **pytorch**, all from emscripten-forge, run with pyjs.
- **Training in a worker**: a whole population learns at once in one world, in a web worker of its own, so the page stays responsive. This is also where an `OffscreenCanvas` comes in: a worker has no DOM, but it can still draw.
- **Algorithms**: CEM, evolution strategies and NEAT in numpy; PPO, A2C, REINFORCE, SAC and TD3 in pytorch.
- **Look inside**: the agent's neural network, live: what it sees, how its neurons fire.
- **Change the code**: every world and every algorithm is a plain Python file. Edit it in the page, press *Apply*, and it runs at once.

```{raw} html
<video class="fwf-video" autoplay loop muted playsinline controls
       poster="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/webgym_walker_network.jpg">
  <source src="https://github.com/emscripten-forge/docs-assets/releases/download/blog-fun-with-forge/webgym_walker_network.mp4" type="video/mp4">
</video>
<p><em>A trained walker and its network, live.</em></p>
<p><button class="fwf-load" data-src="https://derthorsten.github.io/webgym/?env=Ragdoll&checkpoint=ppo" data-height="640">▶ Run webgym right here</button>
or <a href="https://derthorsten.github.io/webgym/" target="_blank" rel="noopener">open it in a new tab</a> (recommended: it likes space).</p>
```

You do not have to train first. webgym comes with pretrained networks, and each link below opens it with that world and loads the network. The agent then acts live in your browser. Test it: try grabbing it, throwing toys at it, or press *Train* to go on learning from there.

```{raw} html
<div class="fwf-grid">
<div><video class="fwf-video" autoplay loop muted playsinline
       poster="https://derthorsten.github.io/webgym/help/videos/ragdoll_pretrained.jpg"
       src="https://derthorsten.github.io/webgym/help/videos/ragdoll_pretrained.mp4"></video>
  <a href="https://derthorsten.github.io/webgym/?env=Ragdoll&checkpoint=ppo" target="_blank" rel="noopener">Ragdoll</a></div>
<div><video class="fwf-video" autoplay loop muted playsinline
       poster="https://derthorsten.github.io/webgym/help/videos/walker_pretrained.jpg"
       src="https://derthorsten.github.io/webgym/help/videos/walker_pretrained.mp4"></video>
  <a href="https://derthorsten.github.io/webgym/?env=Walker&checkpoint=ppo" target="_blank" rel="noopener">Walker</a></div>
<div><video class="fwf-video" autoplay loop muted playsinline
       poster="https://derthorsten.github.io/webgym/help/videos/crawler_pretrained.jpg"
       src="https://derthorsten.github.io/webgym/help/videos/crawler_pretrained.mp4"></video>
  <a href="https://derthorsten.github.io/webgym/?env=Crawler&checkpoint=ppo" target="_blank" rel="noopener">Crawler</a></div>
<div><video class="fwf-video" autoplay loop muted playsinline
       poster="https://derthorsten.github.io/webgym/help/videos/lander_pretrained.jpg"
       src="https://derthorsten.github.io/webgym/help/videos/lander_pretrained.mp4"></video>
  <a href="https://derthorsten.github.io/webgym/?env=LunarLander&checkpoint=reinforce" target="_blank" rel="noopener">LunarLander</a></div>
<div><video class="fwf-video" autoplay loop muted playsinline
       poster="https://derthorsten.github.io/webgym/help/videos/drone_pretrained.jpg"
       src="https://derthorsten.github.io/webgym/help/videos/drone_pretrained.mp4"></video>
  <a href="https://derthorsten.github.io/webgym/?env=Drone&checkpoint=ppo" target="_blank" rel="noopener">Drone</a></div>
<div><video class="fwf-video" autoplay loop muted playsinline
       poster="https://derthorsten.github.io/webgym/help/videos/watercannon_pretrained.jpg"
       src="https://derthorsten.github.io/webgym/help/videos/watercannon_pretrained.mp4"></video>
  <a href="https://derthorsten.github.io/webgym/?env=WaterCannon&balls=2&checkpoint=ppo" target="_blank" rel="noopener">WaterCannon, 2 balls</a></div>
</div>
```


## pyjs-pack: from a directory to a web page

The demos above have something in common: they are a directory with a `main.py`, and a static web page was made from it. The tool for this is [pyjs-pack](https://github.com/DerThorsten/pyjs-pack). The options live in the `pyproject.toml` of the project. This is all that is needed for the Kivy kitchen sink demo:

```toml
[tool.pyjs-pack]
appdir = "app"                       # the directory with main.py
dependencies = ["kivy", "pyb2d3"]    # conda specs, from emscripten-forge
pre-main = "kivy"                    # what the framework needs: kivy, pygame, praylib
```

```bash
pip install pyjs-pack

pyjs-pack build              # writes ./deployment
pyjs-pack serve --open       # http://localhost:8000
```

What it does:

- **Solves at build time**: the dependencies are solved together with Python and pyjs, and pinned in the page. This is the static method from above, done for you.
- **Repacks the packages**: without tests, headers and other things a page does not need.
- **Ships the app directory**: with its data files, images and sounds. It is the working directory in the browser, so usually the same code runs on the desktop.
- **Writes static files only**: the result works on GitHub Pages or any other static hosting. A workflow for GitHub Pages is in its README.

## Your turn

- **Build something**: `pip install pyjs-pack`, a `main.py`, and a push to GitHub Pages.
- **Missing a package?** [Add a recipe](../../development/adding_packages.md) to [emscripten-forge/recipes](https://github.com/emscripten-forge/recipes), or open an issue.

We would love to see what you build.

## About the Author

**Thorsten Beier** is a technical director at QuantStack and passionate about running little games and demos in the browser.

```{raw} html
<script type="module">
  // the runnable code boxes: one python for all of them, loaded on the first click
  const CDN = "https://cdn.jsdelivr.net/npm/@derthorsten/pyjs@7.0.0/dist/index.js";
  let runtime = null;
  let sink = console.log;
  const installed = new Set();
  const getPyjs = () => (runtime ??= import(CDN).then(({ initializePyjsRuntime }) =>
    initializePyjsRuntime({ print: (text) => sink(text), printErr: (text) => sink(text) })));

  // an ordinary highlighted code block (class fwf-run), editable in place, with
  // Run / Reset below it; the class fwf-needs-<package> installs a package first
  for (const box of document.querySelectorAll("div.fwf-run")) {
    const code = box.querySelector("pre");
    const original = code.innerHTML; // with the syntax highlighting, for Reset
    const bar = document.createElement("div");
    bar.className = "fwf-bar";
    bar.innerHTML = "<button>▶ Run</button><button hidden>Reset</button><span></span>";
    const [button, reset, status] = bar.children;
    const out = document.createElement("pre");
    out.className = "fwf-output";
    box.after(bar, out);

    code.contentEditable = "plaintext-only";
    code.spellcheck = false;
    code.addEventListener("input", () => { reset.hidden = false; });
    code.addEventListener("keydown", (e) => {
      const text = { Tab: "    ", Enter: "\n" }[e.key];
      if ((e.ctrlKey || e.metaKey) && e.key === "Enter") button.click();
      else if (text) document.execCommand("insertText", false, text);
      else return;
      e.preventDefault();
    });
    reset.addEventListener("click", () => { code.innerHTML = original; reset.hidden = true; });

    button.addEventListener("click", async () => {
      button.disabled = true;
      out.textContent = "";
      sink = (text) => { out.textContent += text + "\n"; };
      try {
        status.textContent = "loading python…";
        const pyjs = await getPyjs();
        const packages = [...box.classList].filter((name) => name.startsWith("fwf-needs-"))
          .map((name) => name.slice(10)).filter((name) => !installed.has(name));
        if (packages.length) {
          status.textContent = `installing ${packages.join(", ")}…`;
          await pyjs.installPackages(packages);
          packages.forEach((name) => installed.add(name));
        }
        status.textContent = "running…";
        const result = await pyjs.runPythonAsync(code.innerText);
        if (result !== undefined && result !== null) sink(String(result));
        result?.destroy?.();
      } catch (e) {
        sink(String(e?.message ?? e));
      }
      status.textContent = "";
      button.disabled = false;
    });
  }

  // the demos: an iframe, only when asked for
  for (const button of document.querySelectorAll(".fwf-load")) {
    button.addEventListener("click", () => {
      const frame = document.createElement("iframe");
      frame.className = "fwf-frame";
      frame.src = button.dataset.src;
      frame.height = button.dataset.height ?? 560;
      frame.allow = "fullscreen; autoplay; gamepad";
      button.closest("p").before(frame);
      button.remove();
    });
  }
</script>
```
