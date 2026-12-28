// The diffutils package contains the cmp and diff commands. Both return an exit code of 0 if the
// files compared are the same, 1 if they are different and 2 if there is an error.

import assert from 'node:assert/strict';
import { setTimeout as delay } from 'node:timers/promises';

const END_OF_INPUT = '\x04'; // Ctrl-D
const ENTER = '\r';

/**
 * Create two versions of a shopping list that differ in the second and fourth lines, and a copy
 * of the first version.
 */
async function createLists(shell) {
  await shell.run('echo -e "bread\\nmilk\\neggs\\nbutter" > monday.txt');
  await shell.run('echo -e "bread\\nmint\\neggs\\nBUTTER" > friday.txt');
  await shell.run('cp monday.txt copy.txt');
}

export async function cmpDifferent({ shell }) {
  await createLists(shell);
  // The first difference is the third character of the second line. The position is described as
  // a byte or a char depending on the locale.
  assert.match(
    await shell.run('cmp monday.txt friday.txt'),
    /^monday\.txt friday\.txt differ: (byte|char) 9, line 2\n$/,
  );
  assert.equal(await shell.exitCode(), 1);
}

export async function cmpIdentical({ shell }) {
  await createLists(shell);
  assert.equal(await shell.run('cmp monday.txt copy.txt'), '');
  assert.equal(await shell.exitCode(), 0);
}

export async function cmpMissingFile({ shell }) {
  await createLists(shell);
  assert.equal(
    await shell.run('cmp monday.txt missing.txt'),
    'cmp: missing.txt: No such file or directory\n',
  );
  assert.equal(await shell.exitCode(), 2);
}

export async function cmpSilent({ shell }) {
  await createLists(shell);
  // No output, the exit code is the only result.
  assert.equal(await shell.run('cmp -s monday.txt friday.txt'), '');
  assert.equal(await shell.exitCode(), 1);
}

export async function cmpVersion({ shell }) {
  const output = await shell.run('cmp --version');
  assert.equal(output.split('\n')[0], `cmp (GNU diffutils) ${process.env.PKG_VERSION}`);
  assert.equal(await shell.exitCode(), 0);
}

export async function diffBrief({ shell }) {
  await createLists(shell);
  assert.equal(
    await shell.run('diff -q monday.txt friday.txt'),
    'Files monday.txt and friday.txt differ\n',
  );
  assert.equal(await shell.exitCode(), 1);
}

export async function diffIdentical({ shell }) {
  await createLists(shell);
  assert.equal(await shell.run('diff monday.txt copy.txt'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(
    await shell.run('diff -s monday.txt copy.txt'),
    'Files monday.txt and copy.txt are identical\n',
  );
  assert.equal(await shell.exitCode(), 0);
}

export async function diffIgnoreCase({ shell }) {
  await createLists(shell);
  // Only the second line is different if case is ignored.
  assert.equal(await shell.run('diff -i monday.txt friday.txt'), '2c2\n< milk\n---\n> mint\n');
  assert.equal(await shell.exitCode(), 1);
}

export async function diffMissingFile({ shell }) {
  await createLists(shell);
  assert.equal(
    await shell.run('diff monday.txt missing.txt'),
    'diff: missing.txt: No such file or directory\n',
  );
  assert.equal(await shell.exitCode(), 2);
}

export async function diffNormal({ shell }) {
  await createLists(shell);
  assert.equal(
    await shell.run('diff monday.txt friday.txt'),
    '2c2\n< milk\n---\n> mint\n4c4\n< butter\n---\n> BUTTER\n',
  );
  assert.equal(await shell.exitCode(), 1);
}

export async function diffRecursive({ shell }) {
  await shell.run('mkdir week1 week2');
  await shell.run('echo -e "bread\\nmilk" > week1/list.txt');
  await shell.run('echo -e "bread\\nmint" > week2/list.txt');
  await shell.run('echo receipt > week1/paid.txt');
  await shell.run('echo voucher > week2/coupon.txt');
  // Files are compared in alphabetical order.
  assert.equal(
    await shell.run('diff -r week1 week2'),
    'Only in week2: coupon.txt\n' +
      'diff -r week1/list.txt week2/list.txt\n' +
      '2c2\n' +
      '< milk\n' +
      '---\n' +
      '> mint\n' +
      'Only in week1: paid.txt\n',
  );
  assert.equal(await shell.exitCode(), 1);
}

export async function diffStdin({ shell }) {
  await createLists(shell);
  assert.equal(await shell.run('cat copy.txt | diff monday.txt -'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(
    await shell.run('cat friday.txt | diff -i monday.txt -'),
    '2c2\n< milk\n---\n> mint\n',
  );
  assert.equal(await shell.exitCode(), 1);
}

export async function diffTerminalInput({ shell }) {
  await createLists(shell);
  // Lines typed in the terminal are echoed, and are read by diff until the end of input.
  const cmd = shell.run('diff monday.txt -');
  await delay(100);
  await shell.stdin(`bread${ENTER}milk${ENTER}eggs${ENTER}${END_OF_INPUT}`);
  assert.match(await cmd, /^bread\nmilk\neggs\n4d3\n< butter\n$/);
  assert.equal(await shell.exitCode(), 1);
}

export async function diffUnified({ shell }) {
  await createLists(shell);
  // Use labels as the default header lines include the modification times of the files.
  assert.equal(
    await shell.run('diff -u --label before --label after monday.txt friday.txt'),
    '--- before\n' +
      '+++ after\n' +
      '@@ -1,4 +1,4 @@\n' +
      ' bread\n' +
      '-milk\n' +
      '+mint\n' +
      ' eggs\n' +
      '-butter\n' +
      '+BUTTER\n',
  );
  assert.equal(await shell.exitCode(), 1);
}

export async function diffVersion({ shell }) {
  const output = await shell.run('diff --version');
  assert.equal(output.split('\n')[0], `diff (GNU diffutils) ${process.env.PKG_VERSION}`);
  assert.equal(await shell.exitCode(), 0);
}
