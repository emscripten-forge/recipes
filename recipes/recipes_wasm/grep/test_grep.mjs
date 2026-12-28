import assert from 'node:assert/strict';
import { setTimeout as delay } from 'node:timers/promises';

const END_OF_INPUT = '\x04'; // Ctrl-D
const ENTER = '\r';

export async function anchors({ shell }) {
  await shell.run('echo -e "north wind\\nwind north\\na north wind blows" > compass.txt');
  assert.equal(await shell.run("grep '^north' compass.txt"), 'north wind\n');
  assert.equal(await shell.run("grep 'north$' compass.txt"), 'wind north\n');
}

export async function context({ shell }) {
  await shell.run('seq 10 > numbers.txt');
  assert.equal(await shell.run('grep -A 1 5 numbers.txt'), '5\n6\n');
  assert.equal(await shell.run('grep -B 1 5 numbers.txt'), '4\n5\n');
}

export async function count({ shell }) {
  await shell.run('echo -e "apple\\nbanana\\ncherry\\norange\\nmango" > fruit.txt');
  assert.equal(await shell.run('grep -c an fruit.txt'), '3\n');
  assert.equal(await shell.run('grep -c kiwi fruit.txt'), '0\n');
}

export async function exitCodes({ shell }) {
  await shell.run('echo -e "apple\\nbanana\\ncherry\\norange\\nmango" > fruit.txt');

  assert.equal(await shell.run('grep apple fruit.txt'), 'apple\n');
  assert.equal(await shell.exitCode(), 0);

  // No lines match.
  assert.equal(await shell.run('grep kiwi fruit.txt'), '');
  assert.equal(await shell.exitCode(), 1);

  assert.match(
    await shell.run('grep apple missing.txt'),
    /grep: missing\.txt: No such file or directory/,
  );
  assert.equal(await shell.exitCode(), 2);
}

export async function extendedRegex({ shell }) {
  await shell.run('echo -e "color\\ncolour\\ngrey\\ngray\\ncollar" > spelling.txt');
  assert.equal(
    await shell.run("grep -E 'colou?r|grey' spelling.txt"),
    'color\ncolour\ngrey\n',
  );
}

export async function fixedStrings({ shell }) {
  await shell.run('echo -e "a.b\\naxb" > dots.txt');
  // A dot matches any character unless the pattern is a fixed string.
  assert.equal(await shell.run('grep a.b dots.txt'), 'a.b\naxb\n');
  assert.equal(await shell.run('grep -F a.b dots.txt'), 'a.b\n');
}

export async function ignoreCase({ shell }) {
  await shell.run('echo -e "Hello\\nhello\\nHELLO\\ngoodbye" > greetings.txt');
  assert.equal(await shell.run('grep hello greetings.txt'), 'hello\n');
  assert.equal(await shell.run('grep -i hello greetings.txt'), 'Hello\nhello\nHELLO\n');
}

export async function invertMatch({ shell }) {
  await shell.run('echo -e "apple\\nbanana\\ncherry\\norange\\nmango" > fruit.txt');
  assert.equal(await shell.run('grep -v an fruit.txt'), 'apple\ncherry\n');
}

export async function lineNumbers({ shell }) {
  await shell.run('echo -e "apple\\nbanana\\ncherry\\norange\\nmango" > fruit.txt');
  assert.equal(await shell.run('grep -n an fruit.txt'), '2:banana\n4:orange\n5:mango\n');
}

export async function multipleFiles({ shell }) {
  await shell.run('echo -e "alpha\\nbeta" > first.txt');
  await shell.run('echo -e "beta\\ngamma" > second.txt');
  await shell.run('echo delta > third.txt');

  // Each matching line is prefixed with the name of its file.
  assert.equal(
    await shell.run('grep beta first.txt second.txt third.txt'),
    'first.txt:beta\nsecond.txt:beta\n',
  );
  assert.equal(
    await shell.run('grep -l beta first.txt second.txt third.txt'),
    'first.txt\nsecond.txt\n',
  );
}

export async function onlyMatching({ shell }) {
  assert.equal(
    await shell.run("echo order 66 and order 99 | grep -oE '[0-9]+'"),
    '66\n99\n',
  );
}

export async function recursive({ shell }) {
  await shell.run('mkdir -p docs/guide');
  await shell.run('echo needle in the notes > docs/notes.txt');
  await shell.run('echo nothing to see > docs/empty.txt');
  await shell.run('echo another needle > docs/guide/deep.txt');

  // Sorted as the order in which the files are searched is not defined.
  assert.equal(
    await shell.run('grep -rl needle docs | sort'),
    'docs/guide/deep.txt\ndocs/notes.txt\n',
  );
}

export async function stdin({ shell }) {
  assert.equal(await shell.run('seq 20 | grep 7'), '7\n17\n');

  await shell.run('seq 20 > numbers.txt');
  assert.equal(await shell.run('grep 7 < numbers.txt'), '7\n17\n');
}

export async function terminalInput({ shell }) {
  // Lines typed in the terminal are echoed, and are read by grep until the end of input.
  const cmd = shell.run('grep an');
  await delay(100);
  await shell.stdin(`apple${ENTER}banana${ENTER}${END_OF_INPUT}`);
  assert.match(await cmd, /^apple\nbanana\nbanana\n/);
  assert.equal(await shell.exitCode(), 0);
}

export async function version({ shell }) {
  const output = await shell.run('grep --version');
  assert.equal(output.split('\n')[0], `grep (GNU grep) ${process.env.PKG_VERSION}`);
  assert.equal(await shell.exitCode(), 0);
}

export async function wholeWord({ shell }) {
  await shell.run('echo -e "cat\\nconcatenate\\nthe cat sat" > cats.txt');
  assert.equal(await shell.run('grep cat cats.txt'), 'cat\nconcatenate\nthe cat sat\n');
  assert.equal(await shell.run('grep -w cat cats.txt'), 'cat\nthe cat sat\n');
}
