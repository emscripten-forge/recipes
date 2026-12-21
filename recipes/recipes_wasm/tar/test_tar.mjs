// Archives are always read from and written to files in these tests. They are not piped or
// redirected as the shell treats the data it passes between commands as text rather than bytes.
// Compressed archives are not tested as tar runs the compression program as a child process,
// which is not possible here. The members of a directory are archived in an order that is not
// defined, so listings are sorted.

import assert from 'node:assert/strict';
import { setTimeout as delay } from 'node:timers/promises';

const END_OF_INPUT = '\x04'; // Ctrl-D
const ENTER = '\r';

/**
 * Create a directory of files and an archive of it.
 *
 *   recipes
 *   ├── bread.txt
 *   ├── notes.log
 *   └── soups
 *       └── leek.txt
 */
async function createArchive(shell) {
  await shell.run('mkdir -p recipes/soups');
  await shell.run('echo -e "flour\\nwater\\nyeast" > recipes/bread.txt');
  await shell.run('echo tried on Sunday > recipes/notes.log');
  await shell.run('echo leeks and potatoes > recipes/soups/leek.txt');
  await shell.run('tar -cf recipes.tar recipes');
}

export async function create({ shell }) {
  await createArchive(shell);
  assert.equal(await shell.exitCode(), 0);
  // An archive consists of blocks of 512 bytes.
  const size = parseInt(await shell.run('stat -c %s recipes.tar'));
  assert.ok(size > 0 && size % 512 === 0, `unexpected archive size ${size}`);
}

export async function exclude({ shell }) {
  await createArchive(shell);
  assert.equal(await shell.run("tar -cf nologs.tar --exclude '*.log' recipes"), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(
    await shell.run('tar -tf nologs.tar | sort'),
    'recipes/\nrecipes/bread.txt\nrecipes/soups/\nrecipes/soups/leek.txt\n',
  );
}

export async function extract({ shell }) {
  await createArchive(shell);
  await shell.run('mkdir restored');
  assert.equal(await shell.run('tar -xf recipes.tar -C restored'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('ls -1 restored/recipes'), 'bread.txt\nnotes.log\nsoups\n');
  assert.equal(await shell.run('cat restored/recipes/bread.txt'), 'flour\nwater\nyeast\n');
  assert.equal(await shell.run('cat restored/recipes/soups/leek.txt'), 'leeks and potatoes\n');
}

export async function extractMember({ shell }) {
  await createArchive(shell);
  await shell.run('mkdir restored');
  assert.equal(await shell.run('tar -xf recipes.tar -C restored recipes/soups/leek.txt'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('ls -1 restored/recipes'), 'soups\n');
  assert.equal(await shell.run('cat restored/recipes/soups/leek.txt'), 'leeks and potatoes\n');
}

export async function extractToStdout({ shell }) {
  await createArchive(shell);
  assert.equal(await shell.run('tar -xOf recipes.tar recipes/bread.txt'), 'flour\nwater\nyeast\n');
  assert.equal(await shell.exitCode(), 0);
}

export async function filesFromStdin({ shell }) {
  await createArchive(shell);
  // Read the names of the files to archive from stdin.
  assert.equal(
    await shell.run('echo -e "recipes/notes.log\\nrecipes/bread.txt" | tar -cf chosen.tar -T -'),
    '',
  );
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('tar -tf chosen.tar'), 'recipes/notes.log\nrecipes/bread.txt\n');
}

export async function list({ shell }) {
  await createArchive(shell);
  assert.equal(
    await shell.run('tar -tf recipes.tar | sort'),
    'recipes/\n' +
      'recipes/bread.txt\n' +
      'recipes/notes.log\n' +
      'recipes/soups/\n' +
      'recipes/soups/leek.txt\n',
  );
  assert.equal(await shell.run('tar -tf recipes.tar recipes/bread.txt'), 'recipes/bread.txt\n');
  assert.equal(await shell.exitCode(), 0);
}

export async function missingArchive({ shell }) {
  assert.equal(
    await shell.run('tar -tf missing.tar'),
    'tar: missing.tar: Cannot open: No such file or directory\n' +
      'tar: Error is not recoverable: exiting now\n',
  );
  assert.equal(await shell.exitCode(), 2);
}

export async function missingFile({ shell }) {
  assert.equal(
    await shell.run('tar -cf empty.tar missing.txt'),
    'tar: missing.txt: Cannot stat: No such file or directory\n' +
      'tar: Exiting with failure status due to previous errors\n',
  );
  assert.equal(await shell.exitCode(), 2);
}

export async function missingMember({ shell }) {
  await createArchive(shell);
  assert.equal(
    await shell.run('tar -tf recipes.tar recipes/cake.txt'),
    'tar: recipes/cake.txt: Not found in archive\n' +
      'tar: Exiting with failure status due to previous errors\n',
  );
  assert.equal(await shell.exitCode(), 2);
}

export async function stripComponents({ shell }) {
  await createArchive(shell);
  await shell.run('mkdir restored');
  // Remove the leading directory from the names of the files extracted.
  assert.equal(await shell.run('tar -xf recipes.tar -C restored --strip-components=1'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('ls -1 restored'), 'bread.txt\nnotes.log\nsoups\n');
}

export async function terminalInput({ shell }) {
  await createArchive(shell);
  // Names of the files to archive typed in the terminal are echoed, and are read by tar until the
  // end of input.
  const cmd = shell.run('tar -cf chosen.tar -T -');
  await delay(100);
  await shell.stdin(`recipes/bread.txt${ENTER}recipes/soups/leek.txt${ENTER}${END_OF_INPUT}`);
  assert.match(await cmd, /^recipes\/bread\.txt\nrecipes\/soups\/leek\.txt\n$/);
  assert.equal(await shell.exitCode(), 0);
  assert.equal(
    await shell.run('tar -tf chosen.tar'),
    'recipes/bread.txt\nrecipes/soups/leek.txt\n',
  );
}

export async function verbose({ shell }) {
  await createArchive(shell);
  // Creating an archive lists the names of the files added.
  assert.equal(
    await shell.run('tar -cvf soups.tar recipes/soups'),
    'recipes/soups/\nrecipes/soups/leek.txt\n',
  );
  assert.equal(await shell.exitCode(), 0);
  // A verbose listing starts with the permissions, owner, size and modification time of each
  // file. The size of leek.txt is 19 bytes.
  const lines = (await shell.run('tar -tvf soups.tar')).split('\n');
  assert.match(lines[0], /^d\S+ \S+\s+0 \d{4}-\d\d-\d\d \d\d:\d\d recipes\/soups\/$/);
  assert.match(lines[1], /^-\S+ \S+\s+19 \d{4}-\d\d-\d\d \d\d:\d\d recipes\/soups\/leek\.txt$/);
}

export async function version({ shell }) {
  const output = await shell.run('tar --version');
  assert.equal(output.split('\n')[0], `tar (GNU tar) ${process.env.PKG_VERSION}`);
  assert.equal(await shell.exitCode(), 0);
}
