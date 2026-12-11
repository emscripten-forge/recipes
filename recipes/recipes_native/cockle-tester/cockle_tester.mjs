// Test a WebAssembly command package inside a cockle shell in a browser, run in the test phase of a
// rattler-build recipe.
//
// Uses environment variables set by rattler-build:
//   PREFIX:   wasm test environment containing the package under test, cockle_fs, and any other
//             command packages used by the tests such as coreutils.
//   PKG_NAME: name of the package under test.
// Every .js or .mjs file in the current directory is a test file. Each is an ES module that is run
// in node, and each function that it exports is a test, either a default export or named exports.
// Each test is an async function taking `{ shell, crossOriginIsolated }`. `shell` is a helper for
// the cockle shell that is in the browser, it is not the cockle `IShell` itself. It has functions:
//   await shell.run(cmdLine): run a command line in the shell and return its output as a string.
//                             The shell has color enabled, but ANSI escape codes such as those for
//                             colors are removed from the returned output.
//   await shell.exitCode():   return the exit code of the last command run in the shell.
//   await shell.stdin(chars): send terminal input to a running command. `chars` is a string that is
//                             sent one character at a time, or an array of strings that are sent
//                             one at a time for keys that are escape sequences. To use this start
//                             the command using `shell.run` without awaiting it, wait until the
//                             command is ready to accept input using `shell.waitForOutput`, send
//                             the input, and then await the promise returned by `run`.
//   await shell.setSize(rows, columns):
//                             set the size of the shell, which starts as 24 rows and 80 columns. A
//                             running command is notified using SIGWINCH.
//   await shell.waitForOutput(text, timeoutMs = 5000):
//                             wait until the raw output of the running command contains `text`.
//                             Throws an error if this does not happen within `timeoutMs`.
// `crossOriginIsolated` is a boolean for whether the shell is running in a cross-origin isolated
// page. A test fails if the function throws. For example:
//
//   import assert from 'node:assert/strict';
//
//   export default async function ({ shell }) {
//     assert.match(await shell.run('vim --version'), /^VIM - Vi IMproved/);
//     assert.equal(await shell.exitCode(), 0);
//   }
//
// Each test is run twice in headless Chromium, in a fresh cockle shell each time: without
// cross-origin isolation so that cockle uses a comlink web worker and ServiceWorker, and with
// cross-origin isolation so that cockle uses a coincident web worker and SharedArrayBuffer.
//
// The packages available in the shell are those of cockle's cockle-config-base.json that are in the
// test environment, plus the package under test. By default a package has a single module with the
// same name as the package (e.g. bin/vim.js) containing a single command of the same name. If this
// is not correct, add a cockle-config-in.json file to the test files, in the same format that
// cockle uses, e.g. { "packages": { "findutils": { "modules": { "find": {} } } } }

import { spawnSync } from 'node:child_process';
import { existsSync, readdirSync, readFile, readFileSync } from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { stripVTControlCharacters } from 'node:util';

// Directory containing this script, cockle-config-base.json and the dist directory.
const SCRIPT_DIR = path.dirname(fileURLToPath(import.meta.url));

// Directory containing the browser test page and the bundle of cockle.
const DIST_DIR = path.join(SCRIPT_DIR, 'dist');

// Playwright installed in the same environment as cockle-tester.
const PLAYWRIGHT_DIR = path.join(SCRIPT_DIR, '..', '..', 'lib', 'node_modules', 'playwright');

const CONFIG_FILENAME = 'cockle-config.json';
const CONFIG_IN_FILENAME = 'cockle-config-in.json';
const FS_PACKAGE = 'cockle_fs';

// ------------------------------------------------------------------------------------------------
// Utilities
// ------------------------------------------------------------------------------------------------

function fail(message) {
  console.error(`[cockle-tester] Error: ${message}`);
  process.exit(1);
}

function log(message) {
  console.log(`[cockle-tester] ${message}`);
}

function getEnv(name) {
  const value = process.env[name];
  if (!value) {
    fail(`${name} is not set`);
  }
  return value;
}

/**
 * Return time elapsed since `start` (from `performance.now()`) as a string in seconds.
 */
function elapsedSeconds(start) {
  return `${((performance.now() - start) / 1000).toFixed(1)} s`;
}

// ------------------------------------------------------------------------------------------------
// Test environment
// ------------------------------------------------------------------------------------------------

/**
 * Read the conda-meta records of all packages installed in the environment at `prefix`.
 */
function readCondaMeta(prefix) {
  const condaMeta = path.join(prefix, 'conda-meta');
  return readdirSync(condaMeta)
    .filter((f) => f.endsWith('.json'))
    .map((f) => JSON.parse(readFileSync(path.join(condaMeta, f), 'utf8')));
}

/**
 * Return the names of the test files, which are all .js and .mjs files in the current directory.
 */
function findTestFiles() {
  const testFiles = readdirSync('.', { withFileTypes: true })
    .filter((e) => e.isFile() && /\.m?js$/.test(e.name))
    .map((e) => e.name)
    .sort();
  if (testFiles.length === 0) {
    fail(`no .js or .mjs test files found in ${process.cwd()}`);
  }
  return testFiles;
}

/**
 * Create the cockle-config.json that cockle fetches at runtime. This is cockle's base config
 * combined with the optional cockle-config-in.json in the current directory, limited to packages
 * that are installed in the test environment and with the package under test added if necessary.
 * A package in cockle-config-in.json replaces the whole of the same package in the base config.
 */
function createCockleConfig(records, packageName, binDir) {
  const base = JSON.parse(readFileSync(path.join(SCRIPT_DIR, 'cockle-config-base.json'), 'utf8'));
  const extra = existsSync(CONFIG_IN_FILENAME) ? JSON.parse(readFileSync(CONFIG_IN_FILENAME, 'utf8')) : {};
  if (existsSync(CONFIG_IN_FILENAME)) {
    log(`Using ${CONFIG_IN_FILENAME}`);
  }

  const allPackages = { [packageName]: {}, ...base.packages, ...extra.packages };
  if (!records.some((r) => r.name === FS_PACKAGE)) {
    fail(`${FS_PACKAGE} is not in the test environment, add it to the run requirements of the test`);
  }

  const packages = {};
  for (const [name, packageConfig] of Object.entries(allPackages)) {
    const record = records.find((r) => r.name === name);
    if (record === undefined) {
      if (Object.hasOwn(extra.packages ?? {}, name)) {
        fail(`package '${name}' in ${CONFIG_IN_FILENAME} is not in the test environment`);
      }
      continue;
    }

    // Fill in defaults in the same way as cockle's prepare_wasm tool.
    const modules = packageConfig.modules ?? { [name]: {} };
    for (const [moduleName, module] of Object.entries(modules)) {
      module.commands ??= moduleName;
      for (const suffix of ['.js', '.wasm']) {
        const filename = path.join(binDir, moduleName + suffix);
        if (!existsSync(filename)) {
          fail(
            `no such file ${filename} for module '${moduleName}' of package '${name}'; ` +
              `use ${CONFIG_IN_FILENAME} to specify the modules of a package`,
          );
        }
      }
    }

    packages[name] = {
      modules,
      wasm: true,
      version: record.version,
      build_string: record.build,
      platform: record.subdir,
      channel: record.channel,
    };
  }

  return {
    packages,
    aliases: { ...base.aliases, ...extra.aliases },
    environment: { ...base.environment, ...extra.environment },
  };
}

// ------------------------------------------------------------------------------------------------
// HTTP server
// ------------------------------------------------------------------------------------------------

const CONTENT_TYPES = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
};

/**
 * Start an HTTP server on a free port that serves the browser test page and bundle of cockle at its
 * root, `cockleConfig` as /cockle-config.json, and the files of each package in the config from
 * `binDir` as /<package>/<file>. If `coi` is true the headers needed for cross-origin isolation are
 * sent with every response. Returns the server and its base URL.
 */
async function startServer(cockleConfig, binDir, coi) {
  const headers = coi
    ? { 'Cross-Origin-Opener-Policy': 'same-origin', 'Cross-Origin-Embedder-Policy': 'require-corp' }
    : {};
  const configJson = JSON.stringify(cockleConfig, null, 2);

  const server = http.createServer((req, res) => {
    let urlPath = decodeURIComponent(new URL(req.url, 'http://localhost').pathname);
    if (urlPath === '/') {
      urlPath = '/index.html';
    }
    if (urlPath === `/${CONFIG_FILENAME}`) {
      res.writeHead(200, { ...headers, 'Content-Type': CONTENT_TYPES['.json'] }).end(configJson);
      return;
    }

    // /<package>/<file> is served from binDir, everything else from DIST_DIR.
    const components = urlPath.split('/');
    const isPackage = components.length === 3 && Object.hasOwn(cockleConfig.packages, components[1]);
    const dir = isPackage ? binDir : DIST_DIR;
    const filePath = path.join(dir, isPackage ? components[2] : urlPath);
    if (!filePath.startsWith(dir + path.sep)) {
      res.writeHead(403, headers).end();
      return;
    }
    readFile(filePath, (err, data) => {
      if (err) {
        res.writeHead(404, headers).end();
      } else {
        const contentType = CONTENT_TYPES[path.extname(filePath)] ?? 'application/octet-stream';
        res.writeHead(200, { ...headers, 'Content-Type': contentType }).end(data);
      }
    });
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  return { server, url: `http://127.0.0.1:${server.address().port}` };
}

// ------------------------------------------------------------------------------------------------
// Running tests
// ------------------------------------------------------------------------------------------------

/**
 * Launch headless Chromium using the playwright installed alongside cockle-tester, installing the
 * browser first if necessary. Returns the browser.
 */
async function launchBrowser() {
  if (!existsSync(path.join(PLAYWRIGHT_DIR, 'index.mjs'))) {
    fail(`playwright not found in ${PLAYWRIGHT_DIR}`);
  }
  log('Installing Chromium for playwright');
  const install = spawnSync(process.execPath, [path.join(PLAYWRIGHT_DIR, 'cli.js'), 'install', 'chromium'], {
    stdio: 'inherit',
  });
  if (install.status !== 0) {
    fail('failed to install Chromium for playwright');
  }
  const { chromium } = await import(path.join(PLAYWRIGHT_DIR, 'index.mjs'));
  return await chromium.launch();
}

/**
 * Run a test function in a fresh cockle shell in a new browser context using `mode`, so that tests
 * are isolated from each other. `mode` has a `name`, the `url` of the HTTP server to use, and
 * whether it is `crossOriginIsolated`.
 * Returns whether the test passed.
 */
async function runTest(browser, mode, testName, testFunction) {
  const name = `${testName}, ${mode.name}`;
  const start = performance.now();

  const context = await browser.newContext();
  let passed = false;
  try {
    const page = await context.newPage();
    // Show errors from the browser, such as cockle failing to load a command.
    page.on('pageerror', (error) => console.error(`[browser] ${error}`));
    page.on('console', (message) => {
      if (message.type() === 'error') {
        console.error(`[browser] ${message.text()}`);
      }
    });

    await page.goto(`${mode.url}/`);
    await page.waitForFunction(() => globalThis.cockleTester !== undefined);
    await page.evaluate(() => globalThis.cockleTester.start());

    // Helper for the cockle shell in the browser.
    const shell = {
      run: (commandLine) => {
        const promise = page
          .evaluate((commandLine) => globalThis.cockleTester.run(commandLine), commandLine)
          .then(stripVTControlCharacters);
        // A test may fail before it awaits the promise of a command that is still running, which
        // is then rejected when the page is closed. Avoid this being an unhandled rejection.
        promise.catch(() => {});
        return promise;
      },
      exitCode: () => page.evaluate(() => globalThis.cockleTester.exitCode()),
      stdin: (chars) => page.evaluate((chars) => globalThis.cockleTester.stdin(chars), chars),
      setSize: (rows, columns) =>
        page.evaluate(([rows, columns]) => globalThis.cockleTester.setSize(rows, columns), [rows, columns]),
      waitForOutput: (text, timeoutMs = 5000) =>
        page.evaluate(
          ([text, timeoutMs]) => globalThis.cockleTester.waitForOutput(text, timeoutMs),
          [text, timeoutMs],
        ),
    };
    await testFunction({ shell, crossOriginIsolated: mode.crossOriginIsolated });
    passed = true;
  } catch (error) {
    console.error(error);
  } finally {
    await context.close();
  }

  log(`${passed ? 'PASSED' : 'FAILED'} ${name} (${elapsedSeconds(start)})`);
  return passed;
}

// ------------------------------------------------------------------------------------------------
// Main
// ------------------------------------------------------------------------------------------------

const totalStart = performance.now();

const prefix = getEnv('PREFIX');
const packageName = getEnv('PKG_NAME');
const binDir = path.join(prefix, 'bin');

const records = readCondaMeta(prefix);
const testFiles = findTestFiles();
const cockleConfig = createCockleConfig(records, packageName, binDir);

log(`Package under test: ${packageName}`);
log(`Packages in shell: ${Object.keys(cockleConfig.packages).join(', ')}`);
log(`Test files: ${testFiles.join(', ')}`);

// Load the test functions before starting anything that needs to be shut down. Each function
// exported by a test file is a test, named after the test file and the name of the export.
const testFunctions = new Map();
for (const testFile of testFiles) {
  const module = await import(pathToFileURL(path.resolve(testFile)).href);
  const exports = Object.entries(module).filter(([, value]) => typeof value === 'function');
  if (exports.length === 0) {
    fail(`test file ${testFile} does not export any functions`);
  }
  for (const [exportName, testFunction] of exports) {
    const testName = exportName === 'default' ? testFile : `${testFile}: ${exportName}`;
    testFunctions.set(testName, testFunction);
  }
}

const servers = [];
let browser;
let nTests = 0;
let nFailed = 0;
try {
  const modes = [];
  for (const coi of [false, true]) {
    const { server, url } = await startServer(cockleConfig, binDir, coi);
    servers.push(server);
    modes.push({
      name: coi ? 'cross-origin isolated' : 'not cross-origin isolated',
      url,
      crossOriginIsolated: coi,
    });
  }

  browser = await launchBrowser();

  for (const mode of modes) {
    for (const [testName, testFunction] of testFunctions) {
      nTests++;
      if (!(await runTest(browser, mode, testName, testFunction))) {
        nFailed++;
      }
    }
  }
} finally {
  await browser?.close();
  for (const server of servers) {
    server.close();
    server.closeAllConnections();
  }
}

log(`${nTests - nFailed} passed, ${nFailed} failed (${elapsedSeconds(totalStart)})`);
process.exitCode = nFailed > 0 ? 1 : 0;
