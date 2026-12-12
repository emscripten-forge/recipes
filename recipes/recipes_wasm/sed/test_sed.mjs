import assert from 'node:assert/strict';
import { setTimeout as delay } from 'node:timers/promises';

const END_OF_INPUT = '\x04'; // Ctrl-D
const ENTER = '\r';

export async function addresses({ shell }) {
  await shell.run('seq 5 > numbers.txt');
  // Line numbers, and the last line.
  assert.equal(await shell.run('sed -n 2,3p numbers.txt'), '2\n3\n');
  assert.equal(await shell.run("sed '$d' numbers.txt"), '1\n2\n3\n4\n');

  // Range between two regular expressions.
  await shell.run('echo -e "intro\\nstart\\nbody\\nend\\noutro" > story.txt');
  assert.equal(await shell.run("sed -n '/start/,/end/p' story.txt"), 'start\nbody\nend\n');
}

export async function appendAndInsert({ shell }) {
  await shell.run('echo -e "first\\nsecond\\nthird" > lines.txt');
  assert.equal(await shell.run("sed '2a appended' lines.txt"), 'first\nsecond\nappended\nthird\n');
  assert.equal(await shell.run("sed '2i inserted' lines.txt"), 'first\ninserted\nsecond\nthird\n');
}

export async function backreferences({ shell }) {
  // Swap two words.
  assert.equal(
    await shell.run("echo hello world | sed -E 's/([a-z]+) ([a-z]+)/\\2 \\1/'"),
    'world hello\n',
  );
}

export async function deleteLines({ shell }) {
  await shell.run('echo -e "apple\\nbanana\\ncherry\\norange\\nmango" > fruit.txt');
  assert.equal(await shell.run('sed /an/d fruit.txt'), 'apple\ncherry\n');
}

export async function errors({ shell }) {
  assert.match(
    await shell.run('sed p missing.txt'),
    /sed: can't read missing\.txt: No such file or directory/,
  );
  assert.equal(await shell.exitCode(), 2);

  assert.match(await shell.run('sed k'), /sed: -e expression #1, char 1: unknown command/);
  assert.equal(await shell.exitCode(), 1);
}

export async function inPlace({ shell }) {
  await shell.run('echo -e "red\\ngreen" > colours.txt');

  assert.equal(await shell.run('sed -i s/green/blue/ colours.txt'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('cat colours.txt'), 'red\nblue\n');

  // Keep a backup of the file before it is modified.
  assert.equal(await shell.run('sed -i.bak s/red/pink/ colours.txt'), '');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('cat colours.txt'), 'pink\nblue\n');
  assert.equal(await shell.run('cat colours.txt.bak'), 'red\nblue\n');
}

export async function multipleExpressions({ shell }) {
  assert.equal(
    await shell.run('echo one two three | sed -e s/one/1/ -e s/three/3/'),
    '1 two 3\n',
  );
  assert.equal(
    await shell.run("echo one two three | sed 's/one/1/; s/two/2/'"),
    '1 2 three\n',
  );
}

export async function stdin({ shell }) {
  assert.equal(await shell.run('seq 3 | sed s/2/two/'), '1\ntwo\n3\n');

  await shell.run('seq 3 > numbers.txt');
  assert.equal(await shell.run('sed s/2/two/ < numbers.txt'), '1\ntwo\n3\n');
}

export async function substitute({ shell }) {
  // First occurrence, and all occurrences.
  assert.equal(await shell.run('echo banana | sed s/a/o/'), 'bonana\n');
  assert.equal(await shell.run('echo banana | sed s/a/o/g'), 'bonono\n');

  // Ignore case.
  assert.equal(await shell.run("echo Hello hello | sed 's/hello/bye/I'"), 'bye hello\n');

  // The matched text.
  assert.equal(await shell.run("echo banana | sed 's/an/[&]/g'"), 'b[an][an]a\n');

  // Alternative delimiter.
  assert.equal(await shell.run("echo /usr/local/bin | sed 's|/usr/local|/opt|'"), '/opt/bin\n');
}

export async function terminalInput({ shell }) {
  // Lines typed in the terminal are echoed, and are read by sed until the end of input.
  const cmd = shell.run('sed s/a/o/');
  await delay(100);
  await shell.stdin(`cat${ENTER}${END_OF_INPUT}`);
  assert.match(await cmd, /^cat\ncot\n/);
  assert.equal(await shell.exitCode(), 0);
}

export async function transliterate({ shell }) {
  assert.equal(await shell.run('echo hello world | sed y/lo/01/'), 'he001 w1r0d\n');
}

export async function version({ shell }) {
  const output = await shell.run('sed --version');
  assert.equal(output.split('\n')[0], `sed (GNU sed) ${process.env.PKG_VERSION}`);
  assert.equal(await shell.exitCode(), 0);
}
