import assert from 'node:assert/strict';

// Start of a line for an entry in a directory that is not the last entry of its parent. tree uses
// non-breaking spaces after the vertical line.
const BAR = '│   ';

/**
 * Create a directory tree to display, including a hidden file.
 */
async function createFiles(shell) {
  await shell.run('mkdir -p garden/beds garden/shed');
  await shell.run('touch garden/beds/carrots.txt garden/beds/peas.txt garden/shed/spade.txt');
  await shell.run('touch garden/plan.md garden/.secret');
}

export async function allFiles({ shell }) {
  await createFiles(shell);
  // Includes the hidden file.
  assert.equal(
    await shell.run('tree -a garden'),
    'garden\n' +
      '├── .secret\n' +
      '├── beds\n' +
      `${BAR}├── carrots.txt\n` +
      `${BAR}└── peas.txt\n` +
      '├── plan.md\n' +
      '└── shed\n' +
      '    └── spade.txt\n' +
      '\n' +
      '3 directories, 5 files\n',
  );
}

export async function basic({ shell }) {
  await createFiles(shell);
  assert.equal(
    await shell.run('tree garden'),
    'garden\n' +
      '├── beds\n' +
      `${BAR}├── carrots.txt\n` +
      `${BAR}└── peas.txt\n` +
      '├── plan.md\n' +
      '└── shed\n' +
      '    └── spade.txt\n' +
      '\n' +
      '3 directories, 4 files\n',
  );
  assert.equal(await shell.exitCode(), 0);
}

export async function depth({ shell }) {
  await createFiles(shell);
  assert.equal(
    await shell.run('tree -L 1 garden'),
    'garden\n├── beds\n├── plan.md\n└── shed\n\n3 directories, 1 file\n',
  );
}

export async function directoriesOnly({ shell }) {
  await createFiles(shell);
  assert.equal(await shell.run('tree -d garden'), 'garden\n├── beds\n└── shed\n\n3 directories\n');
}

export async function fullPath({ shell }) {
  await createFiles(shell);
  assert.equal(
    await shell.run('tree -f garden'),
    'garden\n' +
      '├── garden/beds\n' +
      `${BAR}├── garden/beds/carrots.txt\n` +
      `${BAR}└── garden/beds/peas.txt\n` +
      '├── garden/plan.md\n' +
      '└── garden/shed\n' +
      '    └── garden/shed/spade.txt\n' +
      '\n' +
      '3 directories, 4 files\n',
  );
}

export async function json({ shell }) {
  await createFiles(shell);
  assert.deepEqual(JSON.parse(await shell.run('tree -J garden')), [
    {
      type: 'directory',
      name: 'garden',
      contents: [
        {
          type: 'directory',
          name: 'beds',
          contents: [
            { type: 'file', name: 'carrots.txt' },
            { type: 'file', name: 'peas.txt' },
          ],
        },
        { type: 'file', name: 'plan.md' },
        { type: 'directory', name: 'shed', contents: [{ type: 'file', name: 'spade.txt' }] },
      ],
    },
    { type: 'report', directories: 3, files: 4 },
  ]);
}

export async function missingDirectory({ shell }) {
  assert.equal(
    await shell.run('tree missing'),
    'missing  [error opening dir]\n\n0 directories, 0 files\n',
  );
  assert.equal(await shell.exitCode(), 2);
}

export async function noReport({ shell }) {
  await createFiles(shell);
  // Without the final line that reports the number of directories and files.
  assert.equal(
    await shell.run('tree --noreport garden'),
    'garden\n' +
      '├── beds\n' +
      `${BAR}├── carrots.txt\n` +
      `${BAR}└── peas.txt\n` +
      '├── plan.md\n' +
      '└── shed\n' +
      '    └── spade.txt\n',
  );
}

export async function pattern({ shell }) {
  await createFiles(shell);
  // Only show files that match a pattern.
  assert.equal(
    await shell.run("tree -P '*.txt' garden"),
    'garden\n' +
      '├── beds\n' +
      `${BAR}├── carrots.txt\n` +
      `${BAR}└── peas.txt\n` +
      '└── shed\n' +
      '    └── spade.txt\n' +
      '\n' +
      '3 directories, 3 files\n',
  );
  // Do not show files and directories that match a pattern.
  assert.equal(
    await shell.run('tree -I shed garden'),
    'garden\n' +
      '├── beds\n' +
      `${BAR}├── carrots.txt\n` +
      `${BAR}└── peas.txt\n` +
      '└── plan.md\n' +
      '\n' +
      '2 directories, 3 files\n',
  );
}

export async function version({ shell }) {
  const expected = `tree v${process.env.PKG_VERSION} `;
  const output = await shell.run('tree --version');
  assert.equal(output.slice(0, expected.length), expected);
  assert.equal(await shell.exitCode(), 0);
}
