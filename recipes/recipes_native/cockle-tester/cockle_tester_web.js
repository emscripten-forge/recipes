// Browser side of cockle-tester, bundled with cockle by rspack in build.sh.
// Defines `globalThis.cockleTester` which is called from cockle_tester.mjs using playwright.

import { delay, Shell, ShellManager } from '@jupyterlite/cockle';

// Fixed prompt so that it can be removed from the output of each command line.
const PROMPT = '$ ';

let shell;
let output = '';

/**
 * Create and start the cockle shell. There is no terminal, the output of the shell is collected in
 * `output`.
 */
async function start() {
  // The page is served at the root of the HTTP server.
  const baseUrl = location.href;

  // The ShellManager and service worker are needed if not cross-origin isolated, and are harmless
  // if cross-origin isolated.
  const shellManager = new ShellManager();
  const browsingContextId = await shellManager.installServiceWorker(baseUrl);

  shell = new Shell({
    color: true,
    outputCallback: text => {
      output += text;
    },
    baseUrl,
    wasmBaseUrl: baseUrl,
    browsingContextId,
    shellManager,
    environment: { PS1: PROMPT }
  });
  await shell.start();
  await shell.setSize({ rows: 24, columns: 80 });
  await delay();
}

/**
 * Run a command line in the shell and return its output. The echo of the command line and the
 * prompt that follows the output are removed, and line endings are converted from '\r\n' to '\n'.
 */
async function run(commandLine) {
  output = '';
  for (const char of commandLine) {
    await shell.input(char);
  }
  await shell.input('\r');
  await delay();

  let ret = output;
  // Remove echo of command line, which is everything up to and including the first '\r\n'.
  const index = ret.indexOf('\r\n');
  ret = index >= 0 ? ret.slice(index + 2) : '';
  if (ret.endsWith(PROMPT)) {
    ret = ret.slice(0, -PROMPT.length);
  }
  return ret.replaceAll('\r\n', '\n');
}

/**
 * Return the exit code of the last command run in the shell.
 */
async function exitCode() {
  return await shell.exitCode();
}

/**
 * Send terminal input to a command that is running in the shell. `chars` is either a string that is
 * sent one character at a time, or an array of strings that are sent one at a time, which allows
 * the use of keys that are multi-character escape sequences.
 * The command must be ready to accept input, use `waitForOutput` to wait for this.
 */
async function stdin(chars) {
  for (const char of chars) {
    await shell.input(char);
    await delay(10);
  }
}

/**
 * Set the size of the shell. If a command is running it is notified using SIGWINCH.
 * Does not wait for the shell, as if a command is running cockle's `setSize` does not resolve until
 * the command has finished.
 */
function setSize(rows, columns) {
  void shell.setSize({ rows, columns });
}

/**
 * Wait until the raw output of the current command line contains `text`. Throws an error if this
 * does not happen within `timeoutMs` milliseconds.
 */
async function waitForOutput(text, timeoutMs) {
  const start = performance.now();
  while (!output.includes(text)) {
    if (performance.now() - start > timeoutMs) {
      throw new Error(`Timed out after ${timeoutMs} ms waiting for output ${JSON.stringify(text)}`);
    }
    await delay(10);
  }
}

globalThis.cockleTester = { exitCode, run, setSize, start, stdin, waitForOutput };
