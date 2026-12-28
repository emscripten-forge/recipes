import assert from 'node:assert/strict';
import { setTimeout as delay } from 'node:timers/promises';

const END_OF_INPUT = '\x04'; // Ctrl-D
const ENTER = '\r';

export async function arithmetic({ shell }) {
  assert.equal(
    await shell.run("awk 'BEGIN { print 7 * 6; print 2 ^ 10; print 17 % 5 }'"),
    '42\n1024\n2\n',
  );
  assert.equal(await shell.run("awk 'BEGIN { printf \"%.2f\\n\", 22 / 7 }'"), '3.14\n');
  assert.equal(await shell.exitCode(), 0);
}

export async function associativeArray({ shell }) {
  await shell.run('echo -e "cat\\ndog\\ncat\\nfish\\ncat\\ndog" > pets.txt');
  // Count the number of times that each animal occurs.
  assert.equal(
    await shell.run(
      "awk '{ count[$1]++ } END { print count[\"cat\"], count[\"dog\"], count[\"fish\"] }' pets.txt",
    ),
    '3 2 1\n',
  );
}

export async function fieldSeparator({ shell }) {
  await shell.run('echo -e "apple,12\\nbanana,30\\ncherry,7" > stock.csv');
  assert.equal(await shell.run("awk -F, '{ print $2 }' stock.csv"), '12\n30\n7\n');
  // Swap the fields and change the separator.
  assert.equal(
    await shell.run("awk -F, -v OFS=: '{ print $2, $1 }' stock.csv"),
    '12:apple\n30:banana\n7:cherry\n',
  );
}

export async function missingFile({ shell }) {
  assert.match(
    await shell.run("awk '{ print }' missing.txt"),
    /awk: can't open file missing\.txt/,
  );
  assert.equal(await shell.exitCode(), 2);
}

export async function patterns({ shell }) {
  await shell.run('echo -e "apple,12\\nbanana,30\\ncherry,7" > stock.csv');
  // Regular expression, comparison and line number.
  assert.equal(await shell.run("awk -F, '/an/ { print $1 }' stock.csv"), 'banana\n');
  assert.equal(await shell.run("awk -F, '$2 > 10 { print $1 }' stock.csv"), 'apple\nbanana\n');
  assert.equal(await shell.run("awk 'NR == 2' stock.csv"), 'banana,30\n');
}

export async function stdin({ shell }) {
  assert.equal(await shell.run("seq 10 | awk '{ sum += $1 } END { print sum }'"), '55\n');

  await shell.run('seq 10 > numbers.txt');
  assert.equal(
    await shell.run("awk '{ sum += $1 } END { print sum / NR }' < numbers.txt"),
    '5.5\n',
  );
}

export async function stringFunctions({ shell }) {
  assert.equal(
    await shell.run(
      "echo hello world | awk '{ print toupper($1), length($0), substr($2, 2, 3) }'",
    ),
    'HELLO 11 orl\n',
  );
  assert.equal(
    await shell.run("echo banana | awk '{ gsub(/an/, \"AN\"); print }'"),
    'bANANa\n',
  );
}

export async function terminalInput({ shell }) {
  // Lines typed in the terminal are echoed, and are read by awk until the end of input.
  const cmd = shell.run("awk '{ print NF }'");
  await delay(100);
  await shell.stdin(`one two three${ENTER}${END_OF_INPUT}`);
  assert.match(await cmd, /^one two three\n3\n/);
  assert.equal(await shell.exitCode(), 0);
}

export async function variables({ shell }) {
  await shell.run('echo -e "one two three\\nfour five" > words.txt');
  assert.equal(
    await shell.run("awk -v label=line '{ print label, NR, \"has\", NF, \"fields\" }' words.txt"),
    'line 1 has 3 fields\nline 2 has 2 fields\n',
  );
}

export async function version({ shell }) {
  assert.equal(await shell.run('awk --version'), `awk version ${process.env.PKG_VERSION}\n`);
  assert.equal(await shell.exitCode(), 0);
}
