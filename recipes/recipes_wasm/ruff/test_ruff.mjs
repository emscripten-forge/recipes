import assert from 'node:assert/strict';

export async function version({ shell }) {
  assert.equal(await shell.run('ruff --version'), `ruff ${process.env.PKG_VERSION}\n`);
  assert.equal(await shell.exitCode(), 0);
}

export async function lintError({ shell }) {
  await shell.run('echo "import os" > bad.py');
  const output = await shell.run('ruff check --no-cache --isolated bad.py');
  assert.match(output, /^F401/m);
  assert.match(output, /--> .*bad\.py:1:8/);
  assert.match(output, /Found 1 error\./);
  assert.equal(await shell.exitCode(), 1);
}

export async function lintClean({ shell }) {
  await shell.run('echo "x = 1" > good.py');
  const output = await shell.run('ruff check --no-cache --isolated good.py');
  assert.match(output, /All checks passed!/);
  assert.equal(await shell.exitCode(), 0);
}

export async function format({ shell }) {
  await shell.run('echo "x=1" > fmt.py');

  let output = await shell.run('ruff format --no-cache --isolated --check fmt.py');
  assert.match(output, /1 file would be reformatted/);
  assert.equal(await shell.exitCode(), 1);

  output = await shell.run('ruff format --no-cache --isolated fmt.py');
  assert.match(output, /1 file reformatted/);
  assert.equal(await shell.exitCode(), 0);

  assert.equal(await shell.run('cat fmt.py'), 'x = 1\n');

  output = await shell.run('ruff format --no-cache --isolated --check fmt.py');
  assert.match(output, /1 file already formatted/);
  assert.equal(await shell.exitCode(), 0);
}
