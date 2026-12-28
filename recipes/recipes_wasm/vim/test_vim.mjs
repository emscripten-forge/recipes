import assert from 'node:assert/strict';
import { setTimeout as delay } from 'node:timers/promises';

const ESCAPE = '\x1b';
const ENTER = '\r';
const UP_ARROW = ESCAPE + '[A';
const LEFT_ARROW = ESCAPE + '[D';
const DOWN_ARROW = ESCAPE + '[B';

/**
 * Create a file containing two lines of text.
 */
async function createTwoLineFile(shell, filename) {
  await shell.run(`echo Some other file > ${filename}`);
  await shell.run(`echo Second line >> ${filename}`);
}

/**
 * Wait for vim to finish starting up, so that it is ready to accept input. The last output of
 * startup is the escape sequence '[?4m'. Beware new versions of vim may use a different escape
 * sequence here.
 */
async function waitForVimReady(shell) {
  await shell.waitForOutput(`${ESCAPE}[?4m`);
}

export async function version({ shell }) {
  // vim only reports the major and minor version, e.g. 9.2 for recipe version 9.2.0.
  const majorMinor = process.env.PKG_VERSION.split('.').slice(0, 2).join('.');
  const expected = `VIM - Vi IMproved ${majorMinor} `;
  const output = await shell.run('vim --version');
  assert.equal(output.slice(0, expected.length), expected);
  assert.equal(await shell.exitCode(), 0);
}

export async function createFile({ shell }) {
  const cmd = shell.run('vim');
  await waitForVimReady(shell);
  await shell.stdin(`ihi QW${ESCAPE}:wq out${ENTER}`);
  await cmd;
  assert.equal(await shell.run('cat out'), 'hi QW\n');
}

export async function addToExistingFile({ shell }) {
  await createTwoLineFile(shell, 'file2');
  const cmd = shell.run('vim file2');
  await waitForVimReady(shell);
  // DOWN_ARROW is sent as a single multi-character escape sequence.
  await shell.stdin([DOWN_ARROW, ...`iNew${ENTER}${ESCAPE}:wq${ENTER}`]);
  await cmd;
  assert.equal(await shell.run('cat file2'), 'Some other file\nNew\nSecond line\n');
}

export async function multiCharacterEscapeSequences({ shell }) {
  // The arrow key escape sequences are sent one character at a time, so vim has to use timeouts
  // to tell them apart from the escape key.
  const cmd = shell.run('vim');
  await waitForVimReady(shell);
  await shell.stdin(
    `iabc${ENTER}def${UP_ARROW}${LEFT_ARROW}${LEFT_ARROW}XY${ESCAPE}:wq out${ENTER}`,
  );
  await cmd;
  assert.equal(await shell.run('cat out'), 'aXYbc\ndef\n');
}

export async function stdinRedirectedFromFile({ shell }) {
  await createTwoLineFile(shell, 'file2');
  const output = await shell.run('vim < file2');
  assert.match(output, /Vim: Warning: Input is not from a terminal/);
}

export async function stdinFromPipe({ shell }) {
  await createTwoLineFile(shell, 'file2');
  const output = await shell.run('cat file2 | vim');
  assert.match(output, /Vim: Warning: Input is not from a terminal/);
}

export async function redrawOnSigwinch({ shell }) {
  await shell.run('seq 50 > lines');
  const cmd = shell.run('vim lines');
  // Wait for vim to finish starting up before resizing, as a resize that arrives during startup is
  // not redrawn in the same way. After startup vim needs a short time to start waiting for input.
  await waitForVimReady(shell);
  await delay(100);

  // The shell starts with 24 rows. After each resize vim clears the screen and redraws lines 1 to
  // (rows - 1), then moves the cursor to the last row to draw the ruler.
  for (const rows of [40, 10]) {
    await shell.setSize(rows, 80);
    await shell.waitForOutput(`\r\n${rows - 1}${ESCAPE}[${rows};`);
  }

  await shell.stdin(`${ESCAPE}:q${ENTER}`);
  await cmd;
}
