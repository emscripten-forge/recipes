// These tests only use local repositories. Subcommands that access a remote repository, such as
// clone, fetch and push, are not tested as they need network access and, as git2cpp is running in
// a browser, a CORS proxy specified using the GIT_CORS_PROXY environment variable.

import assert from 'node:assert/strict';

const ENTER = '\r';

/**
 * Create a repository in the current directory, with the identity needed to commit and an
 * initial commit containing a single file.
 */
async function createRepository(shell) {
  await shell.run('git2cpp init -b main .');
  await shell.run('git2cpp config set user.name "Ada Lovelace"');
  await shell.run('git2cpp config set user.email ada@example.com');
  await shell.run('echo Analytical Engine > README.md');
  await shell.run('git2cpp add README.md');
  await shell.run('git2cpp commit -m "Initial commit"');
}

export async function branches({ shell }) {
  await createRepository(shell);

  assert.equal(await shell.run('git2cpp checkout -b feature'), "Switched to a new branch 'feature'\n");
  await shell.run('echo Work in progress > feature.txt');
  await shell.run('git2cpp add feature.txt');
  await shell.run('git2cpp commit -m "Add feature"');
  assert.equal(await shell.run('git2cpp branch'), '* feature\n  main\n');

  // The file committed on the feature branch is not on the main branch.
  assert.match(await shell.run('git2cpp checkout main'), /^Switched to branch 'main'$/m);
  assert.equal(await shell.run('git2cpp branch'), '  feature\n* main\n');
  assert.equal(await shell.run('ls -1'), 'README.md\n');

  assert.equal(await shell.run('git2cpp branch -d feature'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('git2cpp branch'), '* main\n');
}

export async function commitMessageFromStdin({ shell }) {
  await createRepository(shell);
  await shell.run('echo First draft > draft.txt');
  await shell.run('git2cpp add draft.txt');

  // Without a message on the command line, commit prompts for one.
  const cmd = shell.run('git2cpp commit');
  await shell.waitForOutput('Please enter a commit message:');
  await shell.stdin(`Typed message${ENTER}`);
  await cmd;
  assert.equal(await shell.exitCode(), 0);

  assert.match(await shell.run('git2cpp log -n 1'), /^ {4}Typed message$/m);
}

export async function config({ shell }) {
  await shell.run('git2cpp init -b main .');

  assert.equal(await shell.run('git2cpp config set user.name "Ada Lovelace"'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('git2cpp config get user.name'), 'Ada Lovelace\n');
  assert.match(await shell.run('git2cpp config list'), /^user\.name=Ada Lovelace$/m);

  assert.equal(await shell.run('git2cpp config unset user.name'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.doesNotMatch(await shell.run('git2cpp config list'), /^user\.name=/m);
}

export async function diff({ shell }) {
  await createRepository(shell);
  await shell.run('echo Difference Engine > README.md');

  assert.equal(await shell.run('git2cpp diff --name-status'), 'M\tREADME.md\n');

  const output = await shell.run('git2cpp diff');
  assert.equal(await shell.exitCode(), 0);
  assert.match(output, /^-Analytical Engine$/m);
  assert.match(output, /^\+Difference Engine$/m);
}

export async function emptyCommitMessage({ shell }) {
  await createRepository(shell);
  await shell.run('echo Second thoughts >> README.md');
  await shell.run('git2cpp add README.md');

  // An empty message at the prompt aborts the commit.
  const cmd = shell.run('git2cpp commit');
  await shell.waitForOutput('Please enter a commit message:');
  await shell.stdin(ENTER);
  assert.match(await cmd, /Aborting, no commit message specified\./);
  assert.equal(await shell.exitCode(), 1);
}

export async function init({ shell }) {
  // The directory must already exist if the initial branch is specified using -b.
  await shell.run('mkdir project');
  assert.match(
    await shell.run('git2cpp init -b trunk project'),
    /^Initialized empty Git repository in \/\S*project\/\.git\/\n$/,
  );
  assert.equal(await shell.exitCode(), 0);

  await shell.run('cd project');
  const output = await shell.run('git2cpp status');
  assert.match(output, /^On branch trunk$/m);
  assert.match(output, /^No commit yet$/m);
  assert.equal(await shell.run('git2cpp rev-parse --is-bare-repository'), 'false\n');

  assert.match(await shell.run('git2cpp init .'), /^Reinitialized existing Git repository in /);

  // A bare repository does not have a .git subdirectory. The directory is created if it does not
  // exist.
  await shell.run('cd ..');
  assert.match(
    await shell.run('git2cpp init --bare store.git'),
    /^Initialized empty Git repository in \/\S*store\.git\/\n$/,
  );
  await shell.run('cd store.git');
  assert.equal(await shell.run('git2cpp rev-parse --is-bare-repository'), 'true\n');
}

export async function log({ shell }) {
  await createRepository(shell);
  for (const message of ['Second commit', 'Third commit']) {
    await shell.run(`echo ${message} >> README.md`);
    await shell.run('git2cpp add README.md');
    await shell.run(`git2cpp commit -m "${message}"`);
  }

  // Most recent commit is first.
  const lines = (await shell.run('git2cpp log --oneline')).trimEnd().split('\n');
  assert.equal(lines.length, 3);
  assert.match(lines[0], /^[0-9a-f]+ .*Third commit$/);
  assert.match(lines[1], /^[0-9a-f]+ .*Second commit$/);
  assert.match(lines[2], /^[0-9a-f]+ .*Initial commit$/);

  const output = await shell.run('git2cpp log -n 1');
  assert.equal(await shell.exitCode(), 0);
  assert.match(output, /^commit [0-9a-f]{40}/);
  assert.match(output, /^Author:\s+Ada Lovelace\s+<?ada@example\.com>?$/m);
  assert.match(output, /^Date:\s+\S/m);
  assert.match(output, /^ {4}Third commit$/m);
  assert.doesNotMatch(output, /Second commit/);
}

export async function moveAndRemove({ shell }) {
  await createRepository(shell);
  await shell.run('echo Rename me > old-name.txt');
  await shell.run('echo Remove me > unwanted.txt');
  await shell.run('git2cpp add old-name.txt');
  await shell.run('git2cpp add unwanted.txt');
  await shell.run('git2cpp commit -m "Add two files"');

  // Both subcommands change the working directory as well as the index.
  assert.equal(await shell.run('git2cpp mv old-name.txt new-name.txt'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('git2cpp rm unwanted.txt'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('ls -1'), 'README.md\nnew-name.txt\n');
  assert.equal(await shell.run('cat new-name.txt'), 'Rename me\n');

  assert.match(await shell.run('git2cpp status'), /^Changes to be committed:$/m);
  await shell.run('git2cpp commit -m "Rename one file and remove another"');
  assert.match(await shell.run('git2cpp status'), /^Nothing to commit, working tree clean$/m);
}

export async function statusWorkflow({ shell }) {
  await shell.run('git2cpp init -b main .');
  await shell.run('git2cpp config set user.name "Ada Lovelace"');
  await shell.run('git2cpp config set user.email ada@example.com');

  // Untracked.
  await shell.run('echo Buy punched cards > todo.txt');
  assert.equal(await shell.run('git2cpp status -s'), '?? todo.txt\n');
  assert.match(await shell.run('git2cpp status'), /^Untracked files:$/m);

  // Staged.
  assert.equal(await shell.run('git2cpp add todo.txt'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('git2cpp status -s'), 'A  todo.txt\n');
  assert.match(await shell.run('git2cpp status'), /^Changes to be committed:$/m);

  // Committed.
  await shell.run('git2cpp commit -m "Add list of things to do"');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('git2cpp status -s'), '');
  let output = await shell.run('git2cpp status');
  assert.match(output, /^On branch main$/m);
  assert.match(output, /^Nothing to commit, working tree clean$/m);

  // Modified.
  await shell.run('echo Oil the gears >> todo.txt');
  assert.equal(await shell.run('git2cpp status -s'), ' M todo.txt\n');
  output = await shell.run('git2cpp status');
  assert.equal(await shell.exitCode(), 0);
  assert.match(output, /^Changes not staged for commit:$/m);
}

export async function tags({ shell }) {
  await createRepository(shell);

  // Lightweight and annotated tags.
  assert.equal(await shell.run('git2cpp tag v1.0'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('git2cpp tag -a -m "Second release" v2.0'), '');
  assert.equal(await shell.exitCode(), 0);

  let output = await shell.run('git2cpp tag');
  assert.match(output, /^v1\.0\s*$/m);
  assert.match(output, /^v2\.0\s*$/m);

  assert.match(await shell.run('git2cpp tag -d v1.0'), /^Deleted tag 'v1\.0' \(was [0-9a-f]+\)\n$/);
  output = await shell.run('git2cpp tag');
  assert.doesNotMatch(output, /v1\.0/);
  assert.match(output, /^v2\.0\s*$/m);
}

export async function unknownOption({ shell }) {
  assert.equal(
    await shell.run('git2cpp --unknown'),
    'The following argument was not expected: --unknown\nRun with --help for more information.\n',
  );
  assert.equal(await shell.exitCode(), 109);
}

export async function version({ shell }) {
  const expected = `git2cpp version ${process.env.PKG_VERSION} (libgit2 `;
  const output = await shell.run('git2cpp -v');
  assert.equal(output.slice(0, expected.length), expected);
  assert.equal(await shell.exitCode(), 0);
}
