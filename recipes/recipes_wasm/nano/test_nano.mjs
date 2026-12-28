import assert from 'node:assert/strict';
import { setTimeout as delay } from 'node:timers/promises';

const ESCAPE = '\x1b';
const BACKSPACE = '\x7f';
const ENTER = '\r';
const DOWN_ARROW = ESCAPE + '[B';
const LEFT_ARROW = ESCAPE + '[D';

const CUT_LINE = '\x0b'; // Ctrl-K
const END_OF_LINE = '\x05'; // Ctrl-E
const EXIT = '\x18'; // Ctrl-X
const GO_TO_LINE = '\x1f'; // Ctrl-_
const PASTE = '\x15'; // Ctrl-U
const REPLACE = '\x1c'; // Ctrl-\
const WRITE_FILE = '\x0f'; // Ctrl-O

/**
 * Wait for nano to finish starting up, so that it is ready to accept input. The shortcuts at the
 * bottom of the screen, which include Exit, are written after nano has initialised the terminal.
 */
async function waitForNanoReady(shell) {
  await shell.waitForOutput('Exit');
}

export async function cutAndPaste({ shell }) {
  await shell.run('echo -e "venus\\nmercury\\nearth" > planets.txt');
  const cmd = shell.run('nano planets.txt');
  await waitForNanoReady(shell);
  // Cut the first line and paste it after what was the second line.
  await shell.stdin([CUT_LINE, DOWN_ARROW, PASTE, WRITE_FILE, ENTER, EXIT]);
  await cmd;
  assert.equal(await shell.run('cat planets.txt'), 'mercury\nvenus\nearth\n');
}

export async function editWithinLine({ shell }) {
  await shell.run('echo The quick browwn fox > fox.txt');
  const cmd = shell.run('nano fox.txt');
  await waitForNanoReady(shell);
  // Move the cursor back from the end of the line to delete the extra w.
  await shell.stdin([
    END_OF_LINE,
    ...Array(5).fill(LEFT_ARROW),
    BACKSPACE,
    WRITE_FILE,
    ENTER,
    EXIT,
  ]);
  await cmd;
  assert.equal(await shell.run('cat fox.txt'), 'The quick brown fox\n');
}

export async function exitWithoutSaving({ shell }) {
  await shell.run('echo keep this > original.txt');
  const cmd = shell.run('nano original.txt');
  await waitForNanoReady(shell);
  // Answer no when asked whether to save the modified buffer.
  await shell.stdin(`discard ${EXIT}n`);
  await cmd;
  assert.equal(await shell.run('cat original.txt'), 'keep this\n');
}

export async function goToLine({ shell }) {
  await shell.run('echo -e "red\\norange\\ngreen\\nblue" > rainbow.txt');
  const cmd = shell.run('nano rainbow.txt');
  await waitForNanoReady(shell);
  // Insert the missing colour as a new line 3.
  await shell.stdin(`${GO_TO_LINE}3${ENTER}yellow${ENTER}${WRITE_FILE}${ENTER}${EXIT}`);
  await cmd;
  assert.equal(await shell.run('cat rainbow.txt'), 'red\norange\nyellow\ngreen\nblue\n');
}

export async function newFile({ shell }) {
  const cmd = shell.run('nano shopping.txt');
  await waitForNanoReady(shell);
  await shell.stdin(`eggs${ENTER}flour${WRITE_FILE}${ENTER}${EXIT}`);
  await cmd;
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('cat shopping.txt'), 'eggs\nflour\n');
}

export async function redrawOnResize({ shell }) {
  await shell.run('seq 50 > numbers.txt');
  const cmd = shell.run('nano numbers.txt');
  // After startup nano needs a short time to start waiting for input.
  await waitForNanoReady(shell);
  await delay(100);

  // The shell starts with 24 rows. After each resize nano reinitialises the terminal, setting the
  // scroll region to the new number of rows.
  for (const rows of [40, 10]) {
    await shell.setSize(rows, 80);
    await shell.waitForOutput(`${ESCAPE}[1;${rows}r`);
  }

  await shell.stdin(EXIT);
  await cmd;
}

export async function saveOnExit({ shell }) {
  await shell.run('echo draft > report.txt');
  const cmd = shell.run('nano report.txt');
  await waitForNanoReady(shell);
  // Answer yes when asked whether to save the modified buffer, and accept the filename.
  await shell.stdin(`final ${EXIT}y${ENTER}`);
  await cmd;
  assert.equal(await shell.run('cat report.txt'), 'final draft\n');
}

export async function searchAndReplace({ shell }) {
  await shell.run('echo -e "tea for two\\ntwo for tea" > song.txt');
  const cmd = shell.run('nano song.txt');
  await waitForNanoReady(shell);
  // Replace all occurrences.
  await shell.stdin(`${REPLACE}tea${ENTER}coffee${ENTER}a${WRITE_FILE}${ENTER}${EXIT}`);
  await cmd;
  assert.equal(await shell.run('cat song.txt'), 'coffee for two\ntwo for coffee\n');
}

export async function version({ shell }) {
  const output = await shell.run('nano --version');
  assert.equal(output.split('\n')[0], ` GNU nano, version ${process.env.PKG_VERSION}`);
  assert.equal(await shell.exitCode(), 0);
}
