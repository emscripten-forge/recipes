import assert from 'node:assert/strict';
import { setTimeout as delay } from 'node:timers/promises';

const END_OF_INPUT = '\x04'; // Ctrl-D
const ENTER = '\r';

export async function argument({ shell }) {
  // Pass a string to the filter as a variable.
  assert.equal(
    await shell.run(String.raw`jq -n --arg who world '"hello \($who)"'`),
    '"hello world"\n',
  );
}

export async function arrays({ shell }) {
  assert.equal(await shell.run(`echo '[3,1,2]' | jq length`), '3\n');
  assert.equal(await shell.run(`echo '[3,1,2]' | jq -c 'map(. * 2)'`), '[6,2,4]\n');
  assert.equal(await shell.run(`echo '[3,1,2]' | jq -c 'map(select(. > 1))'`), '[3,2]\n');
  assert.equal(
    await shell.run(
      `echo '[{"n":"b","v":2},{"n":"a","v":1}]' | jq -c 'sort_by(.v) | map(.n)'`,
    ),
    '["a","b"]\n',
  );
}

export async function compactOutput({ shell }) {
  await shell.run(`echo '{"a":1,"b":[2,3]}' > data.json`);
  // Output is pretty-printed by default.
  assert.equal(
    await shell.run('jq . data.json'),
    '{\n  "a": 1,\n  "b": [\n    2,\n    3\n  ]\n}\n',
  );
  assert.equal(await shell.run('jq -c . data.json'), '{"a":1,"b":[2,3]}\n');
  assert.equal(await shell.exitCode(), 0);
}

export async function construct({ shell }) {
  // Create a new object from the fields of another.
  await shell.run(`echo '{"first":"Ada","last":"Lovelace","born":1815}' > person.json`);
  assert.equal(
    await shell.run(
      `jq -c '{name: (.first + " " + .last), century: (.born / 100 | floor + 1)}' person.json`,
    ),
    '{"name":"Ada Lovelace","century":19}\n',
  );
}

export async function exitStatus({ shell }) {
  // Exit code depends on the last output if -e is used.
  assert.equal(await shell.run(`echo '{"ok":true}' | jq -e .ok`), 'true\n');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run(`echo '{"ok":false}' | jq -e .ok`), 'false\n');
  assert.equal(await shell.exitCode(), 1);
}

export async function invalidJson({ shell }) {
  assert.match(await shell.run(`echo '{"a":' | jq .`), /^jq: (parse )?error/);
  assert.equal(await shell.exitCode(), 5);
}

export async function keys({ shell }) {
  // Keys are sorted.
  assert.equal(await shell.run(`echo '{"b":1,"a":2}' | jq -c keys`), '["a","b"]\n');
  assert.equal(await shell.run(`echo '{"b":1,"a":2}' | jq 'has("a")'`), 'true\n');
  assert.equal(await shell.run(`echo '{"b":1,"a":2}' | jq 'has("c")'`), 'false\n');
}

export async function missingFile({ shell }) {
  assert.match(
    await shell.run('jq . missing.json'),
    /jq: error: Could not open (file )?missing\.json: No such file or directory/,
  );
  assert.equal(await shell.exitCode(), 2);
}

export async function rawOutput({ shell }) {
  await shell.run(`echo '{"name":"Ada","langs":["en","fr"]}' > person.json`);
  // Strings are written as JSON, with quotes, unless -r is used.
  assert.equal(await shell.run('jq .name person.json'), '"Ada"\n');
  assert.equal(await shell.run('jq -r .name person.json'), 'Ada\n');
  assert.equal(await shell.run(`jq -r '.langs[]' person.json`), 'en\nfr\n');
}

export async function regex({ shell }) {
  assert.equal(await shell.run(`jq -n '"cockle" | test("^co")'`), 'true\n');
  assert.equal(await shell.run(`jq -n '"cockle" | test("^le")'`), 'false\n');
  assert.equal(await shell.run(`jq -n -r '"banana" | gsub("an"; "AN")'`), 'bANANa\n');
  // Named capture groups.
  assert.equal(
    await shell.run(
      `jq -n -c '"2026-12-15" | capture("(?<year>[0-9]+)-(?<month>[0-9]+)")'`,
    ),
    '{"year":"2026","month":"12"}\n',
  );
}

export async function slurp({ shell }) {
  // Read all of the inputs into a single array.
  assert.equal(await shell.run('seq 4 | jq -s -c .'), '[1,2,3,4]\n');
  assert.equal(await shell.run('seq 4 | jq -s add'), '10\n');
}

export async function stdin({ shell }) {
  await shell.run(`echo '{"a":1,"b":[2,3]}' > data.json`);
  assert.equal(await shell.run('cat data.json | jq -c .b'), '[2,3]\n');
  assert.equal(await shell.run('jq -c .b < data.json'), '[2,3]\n');
}

export async function terminalInput({ shell }) {
  // Lines typed in the terminal are echoed, and are read by jq until the end of input.
  const cmd = shell.run('jq -c .');
  await delay(100);
  await shell.stdin(`{"a": 1}${ENTER}${END_OF_INPUT}`);
  assert.match(await cmd, /^\{"a": 1\}\n\{"a":1\}\n/);
  assert.equal(await shell.exitCode(), 0);
}

export async function version({ shell }) {
  assert.equal(await shell.run('jq --version'), `jq-${process.env.PKG_VERSION}\n`);
  assert.equal(await shell.exitCode(), 0);
}
