// The shell starts with 24 rows, so less initially shows the first 23 lines of a file followed by
// its prompt. The first prompt for a named file is the name of the file, otherwise the prompt is a
// colon or (END) if the end of the file is shown. Tests wait for the last line that is expected to
// be shown, and the prompt if it is not the name of the file, before sending keys to less.

import assert from 'node:assert/strict';
import { setTimeout as delay } from 'node:timers/promises';

const ENTER = '\r';

export async function endOfFile({ shell }) {
  await shell.run('seq 100 > numbers.txt');
  const cmd = shell.run('less numbers.txt');
  await shell.waitForOutput('\n23\r\n');
  await shell.stdin('G');
  await shell.waitForOutput('(END)');
  await shell.stdin('q');
  assert.match(await cmd, /\n100\n\(END\)/);
  assert.equal(await shell.exitCode(), 0);
}

export async function goToLine({ shell }) {
  await shell.run('seq 200 > numbers.txt');
  const cmd = shell.run('less numbers.txt');
  await shell.waitForOutput('\n23\r\n');
  // Line 50 is moved to the top of the screen, so the last line shown is 72.
  await shell.stdin('50g');
  await shell.waitForOutput('72\r\n:');
  await shell.stdin('q');
  assert.doesNotMatch(await cmd, /^73$/m);
}

export async function lineNumbers({ shell }) {
  await shell.run('echo -e "alpha\\nbeta\\ngamma" > greek.txt');
  const cmd = shell.run('less -N greek.txt');
  await shell.waitForOutput('(END)');
  await shell.stdin('q');
  const output = await cmd;
  assert.match(output, /^\s+1 alpha$/m);
  assert.match(output, /^\s+2 beta$/m);
  assert.match(output, /^\s+3 gamma$/m);
}

export async function outputNotTerminal({ shell }) {
  // If stdout is not a terminal less copies its input without waiting for any keys.
  await shell.run('seq 30 > numbers.txt');

  assert.equal(await shell.run('less numbers.txt > copy.txt'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('tail -n 2 copy.txt'), '29\n30\n');

  assert.equal(await shell.run('less numbers.txt | tail -n 2'), '29\n30\n');
  assert.equal(await shell.run('seq 30 | less | head -n 2'), '1\n2\n');
}

export async function pageDown({ shell }) {
  await shell.run('seq 200 > numbers.txt');
  const cmd = shell.run('less numbers.txt');
  await shell.waitForOutput('\n23\r\n');
  // Second screen is lines 24 to 46.
  await shell.stdin(' ');
  await shell.waitForOutput('46\r\n:');
  await shell.stdin('q');
  assert.doesNotMatch(await cmd, /^47$/m);
}

export async function pipeInput({ shell }) {
  // The file to show is read from the pipe, but keys are still read from the terminal.
  const cmd = shell.run('seq 1 5000 | less');
  await shell.waitForOutput('23\r\n:');
  await shell.stdin('q');
  assert.doesNotMatch(await cmd, /^24$/m);
  assert.equal(await shell.exitCode(), 0);
}

export async function quitIfOneScreen({ shell }) {
  // No keys are needed to quit if the whole file fits on the screen.
  await shell.run('echo -e "alpha\\nbeta\\ngamma" > greek.txt');
  assert.match(await shell.run('less -F greek.txt'), /alpha\nbeta\ngamma\n/);
  assert.equal(await shell.exitCode(), 0);
}

export async function redrawOnResize({ shell }) {
  await shell.run('seq 50 > numbers.txt');
  const cmd = shell.run('less numbers.txt');
  // After startup less needs a short time to start waiting for input.
  await shell.waitForOutput('\n23\r\n');
  await delay(100);

  // After each resize less clears the screen and redraws lines 1 to (rows - 1).
  for (const rows of [40, 10]) {
    await shell.setSize(rows, 80);
    await shell.waitForOutput(`\n${rows - 1}\r\n:`);
  }

  await shell.stdin('q');
  await cmd;
}

export async function search({ shell }) {
  // File of 300 lines, with line 150 containing the text to search for.
  await shell.run('seq 149 > haystack.txt');
  await shell.run('echo needle >> haystack.txt');
  await shell.run('seq 151 300 >> haystack.txt');

  const cmd = shell.run('less haystack.txt');
  await shell.waitForOutput('\n23\r\n');
  // The matching line is moved to the top of the screen, so the last line shown is 172.
  await shell.stdin(`/needle${ENTER}`);
  await shell.waitForOutput('172\r\n:');

  // Text that is not in the file. The message is dismissed using the enter key.
  await shell.stdin(`/thimble${ENTER}`);
  await shell.waitForOutput('Pattern not found');
  await shell.stdin(`${ENTER}q`);
  assert.match(await cmd, /needle/);
}

export async function version({ shell }) {
  const output = await shell.run('less --version');
  assert.equal(output.split('\n')[0], `less ${process.env.PKG_VERSION} (PCRE2 regular expressions)`);
  assert.equal(await shell.exitCode(), 0);
}
