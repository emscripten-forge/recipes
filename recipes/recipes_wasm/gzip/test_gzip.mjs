// Compressed data is always read from and written to files in these tests. It is not piped,
// redirected or typed in the terminal as the shell treats the data it passes between commands as
// text rather than bytes.

import assert from 'node:assert/strict';

// Contents of the file created by createNumbers.
const NUMBERS = Array.from({ length: 200 }, (_, i) => `${i + 1}\n`).join('');

/**
 * Create a file of 692 bytes containing the numbers 1 to 200, one per line.
 */
async function createNumbers(shell) {
  await shell.run('seq 200 > numbers.txt');
}

export async function compress({ shell }) {
  await createNumbers(shell);
  assert.equal(await shell.run('gzip numbers.txt'), '');
  assert.equal(await shell.exitCode(), 0);
  // The original file is replaced by a smaller compressed one.
  assert.equal(await shell.run('ls -1'), 'numbers.txt.gz\n');
  const size = parseInt(await shell.run('stat -c %s numbers.txt.gz'));
  assert.ok(size > 0 && size < NUMBERS.length, `unexpected compressed size ${size}`);
}

export async function decompress({ shell }) {
  await createNumbers(shell);
  await shell.run('gzip numbers.txt');
  assert.equal(await shell.run('gzip -d numbers.txt.gz'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('ls -1'), 'numbers.txt\n');
  assert.equal(await shell.run('cat numbers.txt'), NUMBERS);
}

export async function decompressToStdout({ shell }) {
  await createNumbers(shell);
  await shell.run('gzip numbers.txt');
  assert.equal(await shell.run('gzip -dc numbers.txt.gz'), NUMBERS);
  assert.equal(await shell.exitCode(), 0);
  // The compressed file is not removed.
  assert.equal(await shell.run('ls -1'), 'numbers.txt.gz\n');
}

export async function keep({ shell }) {
  await createNumbers(shell);
  assert.equal(await shell.run('gzip -k numbers.txt'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('ls -1'), 'numbers.txt\nnumbers.txt.gz\n');
}

export async function list({ shell }) {
  await createNumbers(shell);
  await shell.run('gzip numbers.txt');
  const lines = (await shell.run('gzip -l numbers.txt.gz')).split('\n');
  assert.match(lines[0], /^\s+compressed\s+uncompressed\s+ratio\s+uncompressed_name$/);
  assert.match(lines[1], /^\s+\d+\s+692\s+\d+\.\d%\s+numbers\.txt$/);
  assert.equal(await shell.exitCode(), 0);
}

export async function missingFile({ shell }) {
  assert.equal(
    await shell.run('gzip missing.txt'),
    'gzip: missing.txt: No such file or directory\n',
  );
  assert.equal(await shell.exitCode(), 1);
}

export async function multipleFiles({ shell }) {
  await shell.run('echo spring > one.txt');
  await shell.run('echo summer > two.txt');
  assert.equal(await shell.run('gzip one.txt two.txt'), '');
  assert.equal(await shell.run('ls -1'), 'one.txt.gz\ntwo.txt.gz\n');
  assert.equal(await shell.run('gzip -dc one.txt.gz two.txt.gz'), 'spring\nsummer\n');
  assert.equal(await shell.exitCode(), 0);
}

export async function notGzipFormat({ shell }) {
  await shell.run('echo This is plain text > plain.gz');
  assert.match(await shell.run('gzip -d plain.gz'), /^\s*gzip: plain\.gz: not in gzip format\n$/);
  assert.equal(await shell.exitCode(), 1);
}

export async function recursive({ shell }) {
  await shell.run('mkdir -p logs/old');
  await shell.run('echo started > logs/today.log');
  await shell.run('echo stopped > logs/old/yesterday.log');
  assert.equal(await shell.run('gzip -r logs'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('ls -1 logs'), 'old\ntoday.log.gz\n');
  assert.equal(await shell.run('ls -1 logs/old'), 'yesterday.log.gz\n');
}

export async function suffix({ shell }) {
  await createNumbers(shell);
  assert.equal(await shell.run('gzip -S .zipped numbers.txt'), '');
  assert.equal(await shell.run('ls -1'), 'numbers.txt.zipped\n');
  assert.equal(await shell.run('gzip -d -S .zipped numbers.txt.zipped'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('cat numbers.txt'), NUMBERS);
}

export async function terminalOutput({ shell }) {
  // Without a file to compress gzip uses stdin and stdout, and refuses to write compressed data
  // to the terminal.
  assert.match(await shell.run('gzip'), /^gzip: compressed data not written to a terminal\./);
  assert.equal(await shell.exitCode(), 1);
}

export async function testIntegrity({ shell }) {
  await createNumbers(shell);
  await shell.run('gzip numbers.txt');
  assert.equal(await shell.run('gzip -t numbers.txt.gz'), '');
  assert.equal(await shell.exitCode(), 0);
}

export async function verbose({ shell }) {
  await createNumbers(shell);
  assert.match(
    await shell.run('gzip -v numbers.txt'),
    /^numbers\.txt:\s+\d+\.\d% -- replaced with numbers\.txt\.gz\n$/,
  );
  assert.equal(await shell.exitCode(), 0);
}

export async function version({ shell }) {
  const output = await shell.run('gzip --version');
  assert.equal(output.split('\n')[0], `gzip ${process.env.PKG_VERSION}`);
  assert.equal(await shell.exitCode(), 0);
}
