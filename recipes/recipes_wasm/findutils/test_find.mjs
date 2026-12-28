// The findutils package only contains the find command. Patterns containing wildcards are quoted
// so that they are passed to find rather than being expanded by the shell, and the output of find
// is sorted as the order in which it visits files and directories is not defined.

import assert from 'node:assert/strict';

/**
 * Create a directory tree to search. The sizes of the files in bytes are shown in brackets.
 *
 *   project
 *   ├── docs
 *   │   ├── ABOUT.TXT (6)
 *   │   └── guide.md (25)
 *   ├── empty-dir
 *   ├── readme.md (19)
 *   └── src
 *       ├── lib
 *       │   ├── scratch.tmp (0)
 *       │   └── util.c (0)
 *       └── main.c (6)
 */
async function createProject(shell) {
  await shell.run('mkdir -p project/docs project/empty-dir project/src/lib');
  await shell.run('echo notes > project/docs/ABOUT.TXT');
  await shell.run('echo Read the guide carefully > project/docs/guide.md');
  await shell.run('echo About this project > project/readme.md');
  await shell.run('touch project/src/lib/scratch.tmp project/src/lib/util.c');
  await shell.run('echo int x > project/src/main.c');
}

export async function deleteFiles({ shell }) {
  await createProject(shell);
  assert.equal(await shell.run("find project -name '*.tmp' -delete"), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run("find project -name '*.tmp'"), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('ls -1 project/src/lib'), 'util.c\n');
}

export async function depth({ shell }) {
  await createProject(shell);
  assert.equal(
    await shell.run('find project -maxdepth 1 | sort'),
    'project\nproject/docs\nproject/empty-dir\nproject/readme.md\nproject/src\n',
  );
  assert.equal(
    await shell.run('find project -mindepth 3 | sort'),
    'project/src/lib/scratch.tmp\nproject/src/lib/util.c\n',
  );
}

export async function empty({ shell }) {
  await createProject(shell);
  // Both files and directories.
  assert.equal(
    await shell.run('find project -empty | sort'),
    'project/empty-dir\nproject/src/lib/scratch.tmp\nproject/src/lib/util.c\n',
  );
}

export async function missingPath({ shell }) {
  assert.match(await shell.run('find missing'), /find: .missing.: No such file or directory/);
  assert.equal(await shell.exitCode(), 1);
}

export async function name({ shell }) {
  await createProject(shell);
  assert.equal(
    await shell.run("find project -name '*.md' | sort"),
    'project/docs/guide.md\nproject/readme.md\n',
  );
  assert.equal(await shell.exitCode(), 0);

  // Match is case sensitive unless -iname is used.
  assert.equal(await shell.run("find project -name '*.txt'"), '');
  assert.equal(await shell.run("find project -iname '*.txt'"), 'project/docs/ABOUT.TXT\n');
}

export async function operators({ shell }) {
  await createProject(shell);
  assert.equal(
    await shell.run("find project -name '*.c' -o -name '*.md' | sort"),
    'project/docs/guide.md\nproject/readme.md\nproject/src/lib/util.c\nproject/src/main.c\n',
  );
  assert.equal(
    await shell.run("find project -type f -not -name '*.md' | sort"),
    'project/docs/ABOUT.TXT\nproject/src/lib/scratch.tmp\nproject/src/lib/util.c\n' +
      'project/src/main.c\n',
  );
}

export async function path({ shell }) {
  await createProject(shell);
  // Unlike -name, the whole of the path is matched.
  assert.equal(
    await shell.run("find project -path '*lib*' | sort"),
    'project/src/lib\nproject/src/lib/scratch.tmp\nproject/src/lib/util.c\n',
  );
}

export async function printf({ shell }) {
  await createProject(shell);
  // Name and size in bytes.
  assert.equal(
    await shell.run(String.raw`find project -name readme.md -printf '%f %s\n'`),
    'readme.md 19\n',
  );
}

export async function size({ shell }) {
  await createProject(shell);
  // Files larger than 10 bytes.
  assert.equal(
    await shell.run('find project -type f -size +10c | sort'),
    'project/docs/guide.md\nproject/readme.md\n',
  );
}

export async function type({ shell }) {
  await createProject(shell);
  assert.equal(
    await shell.run('find project -type d | sort'),
    'project\nproject/docs\nproject/empty-dir\nproject/src\nproject/src/lib\n',
  );
  assert.equal(
    await shell.run('find project -type f | sort'),
    'project/docs/ABOUT.TXT\nproject/docs/guide.md\nproject/readme.md\n' +
      'project/src/lib/scratch.tmp\nproject/src/lib/util.c\nproject/src/main.c\n',
  );
}

export async function version({ shell }) {
  const output = await shell.run('find --version');
  assert.equal(output.split('\n')[0], `find (GNU findutils) ${process.env.PKG_VERSION}`);
  assert.equal(await shell.exitCode(), 0);
}
