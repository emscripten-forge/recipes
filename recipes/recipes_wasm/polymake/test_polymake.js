// Smoke test for the standalone polymake WebAssembly bundle.
//
// The bundle is two scripts driven by a web worker: polymake.js instantiates
// the wasm module, and polymake.data.js unpacks the virtual filesystem image.
// Emscripten's main() additionally needs the data package, so this harness
// initializes without running main, loads the data package, waits until the
// last file in the archive has appeared in the virtual filesystem, and then
// calls main with a small polyhedral computation.
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const dir = process.argv[2];
if (!dir) {
  console.error('usage: node test_polymake.js <polymake-wasm directory>');
  process.exit(2);
}
const args = ['--application', 'polytope', '-e', 'print cube(3)->F_VECTOR, "\\n";'];

let output = '';
const originalLog = console.log;
console.log = (...parts) => { output += parts.join(' ') + '\n'; };
process.argv = [process.argv[0], path.join(dir, 'polymake.js'), ...args];
global.require = require;
global.__dirname = dir;
global.__filename = path.join(dir, 'polymake.js');
global.Module = {
  noInitialRun: true,
  locateFile: (name) => path.join(dir, name),
  onRuntimeInitialized: async () => {
    try {
      vm.runInThisContext(fs.readFileSync(path.join(dir, 'polymake.data.js'), 'utf8'));
      // singular.idx is the last file in the archive, so its presence means
      // the whole data package has been unpacked into the virtual filesystem.
      let ready = false;
      for (let i = 0; i < 600 && !ready; i++) {
        try {
          ready = !!Module.FS.lookupPath('/polymake/singular/singular.idx').node;
        } catch (e) {}
        if (!ready) await new Promise((resolve) => setTimeout(resolve, 100));
      }
      if (!ready) throw new Error('polymake.data was not unpacked');
      const status = Module.callMain(args);
      if (status !== 0) throw new Error(`polymake exited with status ${status}`);
      if (!output.includes('8 12 6')) {
        throw new Error(`unexpected polymake output: ${JSON.stringify(output)}`);
      }
      originalLog('polymake smoke test passed');
    } catch (e) {
      originalLog(`FAIL: ${e.stack || e}`);
      process.exitCode = 1;
    }
  },
};
vm.runInThisContext(fs.readFileSync(path.join(dir, 'polymake.js'), 'utf8'));
