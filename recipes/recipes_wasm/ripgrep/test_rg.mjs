// The command in the ripgrep package is rg. As the output of rg is a terminal, -N is used to avoid
// line numbers when a single file or stdin is searched, and --sort path when a directory is
// searched as the order in which files are searched is otherwise not defined.

import assert from 'node:assert/strict';
import { setTimeout as delay } from 'node:timers/promises';

const END_OF_INPUT = '\x04'; // Ctrl-D
const ENTER = '\r';

export async function context({ shell }) {
  await shell.run('seq 10 > numbers.txt');
  assert.equal(await shell.run('rg -N -C 1 5 numbers.txt'), '4\n5\n6\n');
}

export async function count({ shell }) {
  await shell.run('echo -e "apple\\nbanana\\ncherry\\norange\\nmango" > fruit.txt');
  assert.equal(await shell.run('rg -c an fruit.txt'), '3\n');
}

export async function filesWithMatches({ shell }) {
  await shell.run('mkdir letters');
  await shell.run('echo -e "alpha\\nbeta" > letters/first.txt');
  await shell.run('echo -e "beta\\ngamma" > letters/second.txt');
  await shell.run('echo delta > letters/third.txt');
  assert.equal(
    await shell.run('rg -l beta --sort path letters'),
    'letters/first.txt\nletters/second.txt\n',
  );
}

export async function fixedStrings({ shell }) {
  await shell.run('echo -e "a.b\\naxb" > dots.txt');
  // A dot matches any character unless the pattern is a fixed string.
  assert.equal(await shell.run('rg -N a.b dots.txt'), 'a.b\naxb\n');
  assert.equal(await shell.run('rg -N -F a.b dots.txt'), 'a.b\n');
}

export async function glob({ shell }) {
  await shell.run('mkdir code');
  await shell.run('echo import os > code/script.py');
  await shell.run('echo import fs > code/script.js');
  await shell.run('echo import nothing > code/readme.md');

  // Include and exclude files using their names.
  assert.equal(await shell.run("rg -l import -g '*.py' code"), 'code/script.py\n');
  assert.equal(
    await shell.run("rg -l import -g '!*.md' --sort path code"),
    'code/script.js\ncode/script.py\n',
  );
}

export async function hiddenFiles({ shell }) {
  await shell.run('mkdir drawer');
  await shell.run('echo secret needle > drawer/.hidden.txt');
  await shell.run('echo needle > drawer/visible.txt');

  // Hidden files are not searched by default.
  assert.equal(await shell.run('rg -l needle --sort path drawer'), 'drawer/visible.txt\n');
  assert.equal(
    await shell.run('rg -l needle --hidden --sort path drawer'),
    'drawer/.hidden.txt\ndrawer/visible.txt\n',
  );
}

export async function ignoreCase({ shell }) {
  await shell.run('echo -e "Hello\\nhello\\nHELLO\\ngoodbye" > greetings.txt');
  assert.equal(await shell.run('rg -N hello greetings.txt'), 'hello\n');
  assert.equal(await shell.run('rg -N -i hello greetings.txt'), 'Hello\nhello\nHELLO\n');
}

export async function ignoreFile({ shell }) {
  await shell.run('mkdir -p app/build app/src');
  await shell.run('echo build/ > app/.ignore');
  await shell.run('echo needle > app/build/output.txt');
  await shell.run('echo needle > app/src/main.txt');

  // Files matching the patterns in a .ignore file are not searched by default.
  assert.equal(await shell.run('rg -l needle --sort path app'), 'app/src/main.txt\n');
  assert.equal(
    await shell.run('rg -l needle --no-ignore --sort path app'),
    'app/build/output.txt\napp/src/main.txt\n',
  );
}

export async function invertMatch({ shell }) {
  await shell.run('echo -e "apple\\nbanana\\ncherry\\norange\\nmango" > fruit.txt');
  assert.equal(await shell.run('rg -N -v an fruit.txt'), 'apple\ncherry\n');
}

export async function lineNumbers({ shell }) {
  await shell.run('echo -e "apple\\nbanana\\ncherry\\norange\\nmango" > fruit.txt');
  assert.equal(await shell.run('rg -n an fruit.txt'), '2:banana\n4:orange\n5:mango\n');
}

export async function missingFile({ shell }) {
  assert.match(
    await shell.run('rg needle missing.txt'),
    /rg: missing\.txt: .*No such file or directory/,
  );
  assert.equal(await shell.exitCode(), 2);
}

export async function noMatch({ shell }) {
  await shell.run('echo -e "apple\\nbanana\\ncherry\\norange\\nmango" > fruit.txt');

  assert.equal(await shell.run('rg -N apple fruit.txt'), 'apple\n');
  assert.equal(await shell.exitCode(), 0);

  assert.equal(await shell.run('rg -N kiwi fruit.txt'), '');
  assert.equal(await shell.exitCode(), 1);
}

export async function onlyMatching({ shell }) {
  assert.equal(await shell.run("echo order 66 and order 99 | rg -N -o '[0-9]+'"), '66\n99\n');
}

export async function pcre2({ shell }) {
  await shell.run('echo -e "foobar\\nfoobaz" > words.txt');
  // Lookahead is only supported by the PCRE2 regular expression engine.
  assert.equal(await shell.run("rg -N -P 'foo(?=bar)' words.txt"), 'foobar\n');
  assert.equal(await shell.exitCode(), 0);
}

export async function recursive({ shell }) {
  await shell.run('mkdir -p docs/guide');
  await shell.run('echo needle in the notes > docs/notes.txt');
  await shell.run('echo nothing to see > docs/empty.txt');
  await shell.run('echo another needle > docs/guide/deep.txt');
  assert.equal(
    await shell.run('rg -n --no-heading --sort path needle docs'),
    'docs/guide/deep.txt:1:another needle\ndocs/notes.txt:1:needle in the notes\n',
  );
}

export async function replace({ shell }) {
  assert.equal(await shell.run('echo hello world | rg -N world -r there'), 'hello there\n');
}

export async function stdin({ shell }) {
  assert.equal(await shell.run('seq 20 | rg -N 7'), '7\n17\n');

  await shell.run('seq 20 > numbers.txt');
  assert.equal(await shell.run('rg -N 7 < numbers.txt'), '7\n17\n');
}

export async function terminalInput({ shell }) {
  // Lines typed in the terminal are echoed, and are read by rg until the end of input. A path of
  // - is needed for rg to search stdin when it is a terminal.
  const cmd = shell.run('rg -N an -');
  await delay(100);
  await shell.stdin(`apple${ENTER}banana${ENTER}${END_OF_INPUT}`);
  assert.match(await cmd, /^apple\nbanana\nbanana\n/);
  assert.equal(await shell.exitCode(), 0);
}

export async function version({ shell }) {
  const expected = `ripgrep ${process.env.PKG_VERSION}`;
  const output = await shell.run('rg --version');
  assert.equal(output.slice(0, expected.length), expected);
  assert.equal(await shell.exitCode(), 0);
}

export async function wholeWord({ shell }) {
  await shell.run('echo -e "cat\\nconcatenate\\nthe cat sat" > cats.txt');
  assert.equal(await shell.run('rg -N cat cats.txt'), 'cat\nconcatenate\nthe cat sat\n');
  assert.equal(await shell.run('rg -N -w cat cats.txt'), 'cat\nthe cat sat\n');
}
