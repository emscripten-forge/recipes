import assert from 'node:assert/strict';

export async function checksums({ shell }) {
  await shell.run('echo emscripten-forge > word.txt');

  const digests = {
    md5sum: '2a99a8d36c5a5f1588ee51b859f9dd87',
    sha1sum: '30db55679b2ce2801a99f773436c3c53da442fff',
    sha224sum: '081d309b5597043fabd54dcb8a75a0e5d29f671c6ede1d035ebb2c74',
    sha256sum: '202744d5a0fbb431bec5b6fa3675fd920754f9d25098c5c9daa264d301a0cfd4',
    sha384sum:
      'e9a10282608d53e50be7fa2011fedb727967f96025bcb2bb0acafa22b63f13b2d3ff067c958bdfa558db05456e6ddcf5',
    sha512sum:
      'd5faac4957f1deeae846f285e5eb49e323a1c4608fbdd37680eceb37fbc2535b883f10cfc19ae9931a0e151d1a556fb665fd04ff9190a80bb5a4662023e7adb2',
  };
  for (const [command, digest] of Object.entries(digests)) {
    assert.equal(await shell.run(`${command} word.txt`), `${digest}  word.txt\n`);
  }

  // Verify a checksum file, before and after the file it refers to is modified.
  await shell.run('sha256sum word.txt > word.sha256');
  assert.equal(await shell.run('sha256sum -c word.sha256'), 'word.txt: OK\n');
  assert.equal(await shell.exitCode(), 0);

  await shell.run('echo modified >> word.txt');
  assert.match(await shell.run('sha256sum -c word.sha256'), /^word\.txt: FAILED$/m);
  assert.equal(await shell.exitCode(), 1);
}

export async function encoding({ shell }) {
  await shell.run('echo emscripten-forge > word.txt');

  assert.equal(await shell.run('base64 word.txt'), 'ZW1zY3JpcHRlbi1mb3JnZQo=\n');
  assert.equal(await shell.run('base64 -w 8 word.txt'), 'ZW1zY3Jp\ncHRlbi1m\nb3JnZQo=\n');
  assert.equal(await shell.run('base32 word.txt'), 'MVWXGY3SNFYHIZLOFVTG64THMUFA====\n');

  // Round trip via a file and via a pipe.
  await shell.run('base64 word.txt > word.b64');
  assert.equal(await shell.run('base64 -d word.b64'), 'emscripten-forge\n');
  assert.equal(await shell.run('base32 word.txt | base32 -d'), 'emscripten-forge\n');

  assert.match(await shell.run('echo "%%%%" | base64 -d'), /base64: invalid input/);
  assert.equal(await shell.exitCode(), 1);
}

export async function environment({ shell }) {
  assert.match(await shell.run('env FRUIT=mango'), /^FRUIT=mango$/m);
  assert.match(await shell.run('env GREETING="hello world"'), /^GREETING='hello world'$/m);

  const start = performance.now();
  assert.equal(await shell.run('sleep 0.3'), '');
  assert.ok(performance.now() - start >= 300, 'sleep for at least 0.3 s');
  assert.equal(await shell.exitCode(), 0);
}

export async function errors({ shell }) {
  assert.match(
    await shell.run('cat missing.txt'),
    /cat: missing\.txt: No such file or directory/,
  );
  assert.equal(await shell.exitCode(), 1);

  assert.match(
    await shell.run('ls missing.txt'),
    /ls: cannot access 'missing\.txt': No such file or directory/,
  );
  assert.equal(await shell.exitCode(), 2);

  assert.match(
    await shell.run('cp missing.txt copy.txt'),
    /cp: cannot stat 'missing\.txt': No such file or directory/,
  );
  assert.equal(await shell.exitCode(), 1);
}

export async function fileTree({ shell }) {
  await shell.run('mkdir -p project/src/lib');
  await shell.run('touch project/src/main.c');
  await shell.run('echo Remember the milk > project/notes.txt');
  assert.equal(await shell.run('ls -1 project'), 'notes.txt\nsrc\n');
  assert.equal(await shell.run('ls -1 project/src'), 'lib\nmain.c\n');

  await shell.run('cp project/notes.txt project/src/lib/notes.bak');
  assert.equal(await shell.run('cat project/src/lib/notes.bak'), 'Remember the milk\n');
  assert.equal(await shell.run('cat project/notes.txt'), 'Remember the milk\n');

  await shell.run('mv project/src/main.c project/src/app.c');
  assert.equal(await shell.run('ls -1 project/src'), 'app.c\nlib\n');

  // Target of a symbolic link is relative to the directory containing the link.
  await shell.run('ln -s notes.txt project/link');
  assert.equal(await shell.run('cat project/link'), 'Remember the milk\n');

  assert.match(await shell.run('rmdir project'), /rmdir: failed to remove 'project'/);
  assert.equal(await shell.exitCode(), 1);

  assert.equal(await shell.run('rm -r project'), '');
  assert.equal(await shell.exitCode(), 0);

  assert.match(
    await shell.run('ls project'),
    /ls: cannot access 'project': No such file or directory/,
  );
  assert.equal(await shell.exitCode(), 2);
}

export async function headAndTail({ shell }) {
  assert.equal(await shell.run('seq 1 100 | head -n 3'), '1\n2\n3\n');
  assert.equal(await shell.run('seq 1 100 | tail -n 2'), '99\n100\n');
  assert.equal(await shell.run('seq 2 3 11'), '2\n5\n8\n11\n');
  assert.equal(await shell.run('seq -s , 5'), '1,2,3,4,5\n');

  await shell.run('seq 100 > numbers');
  assert.equal(await shell.run('head -n 2 numbers'), '1\n2\n');
  assert.equal(await shell.run('tail -n 1 numbers'), '100\n');

  assert.equal(await shell.run('expr 6 + 7'), '13\n');
  assert.equal(await shell.exitCode(), 0);

  // expr has an exit code of 1 if the result is zero.
  assert.equal(await shell.run('expr 2 - 2'), '0\n');
  assert.equal(await shell.exitCode(), 1);
}

export async function joinFiles({ shell }) {
  // Files to join must be sorted on the join field.
  await shell.run('echo -e "apple,12\\nbanana,30\\ncherry,7" > quantity.csv');
  await shell.run('echo -e "apple,0.50\\nbanana,0.25\\ncherry,3.00" > price.csv');
  assert.equal(
    await shell.run('join -t, quantity.csv price.csv'),
    'apple,12,0.50\nbanana,30,0.25\ncherry,7,3.00\n',
  );
}

export async function metadata({ shell }) {
  await shell.run('echo -n 0123456789 > ten');
  assert.equal(await shell.run('stat -c %s ten'), '10\n');
  assert.equal(await shell.run('du -b ten'), '10\tten\n');

  await shell.run('chmod 600 ten');
  assert.equal(await shell.run('stat -c %a ten'), '600\n');

  // Modification time is set and reported in the same local time zone.
  await shell.run('touch -d 2021-03-04 ten');
  assert.match(await shell.run('stat -c %y ten'), /^2021-03-04 00:00:00/);

  // One day after the start of the Unix epoch.
  assert.equal(await shell.run('date -u -d @86400 +%Y-%m-%d'), '1970-01-02\n');
  assert.match(await shell.run('date +%Y'), /^\d{4}\n$/);
}

export async function paths({ shell }) {
  assert.equal(await shell.run('basename /usr/local/lib/libz.so.1'), 'libz.so.1\n');
  assert.equal(await shell.run('basename report.tar.gz .gz'), 'report.tar\n');
  assert.equal(await shell.run('dirname /usr/local/lib/libz.so.1'), '/usr/local/lib\n');

  const cwd = (await shell.run('pwd')).trimEnd();
  assert.match(cwd, /^\/\S+$/);

  await shell.run('mkdir -p outer/inner');
  assert.equal(await shell.run('realpath outer/inner/../inner'), `${cwd}/outer/inner\n`);

  await shell.run('cd outer/inner');
  assert.equal(await shell.run('pwd'), `${cwd}/outer/inner\n`);
}

export async function redirection({ shell }) {
  const haiku = 'An old silent pond\nA frog jumps in\nSplash\n';
  await shell.run('echo -e "An old silent pond\\nA frog jumps in\\nSplash" > haiku.txt');

  assert.equal(await shell.run('cat haiku.txt'), haiku);
  assert.equal(await shell.run('cat < haiku.txt'), haiku);
  assert.equal(await shell.run('cat haiku.txt | cat'), haiku);

  // tee writes to both stdout and a file.
  assert.equal(await shell.run('echo first | tee log.txt'), 'first\n');
  assert.equal(await shell.run('echo second | tee -a log.txt'), 'second\n');
  assert.equal(await shell.run('cat log.txt'), 'first\nsecond\n');

  // Large file.
  await shell.run('seq 20000 > big.txt');
  const lines = (await shell.run('cat big.txt')).trimEnd().split('\n');
  assert.equal(lines.length, 20000);
  assert.equal(lines[0], '1');
  assert.equal(lines[19999], '20000');
}

export async function terminal({ shell }) {
  assert.equal(await shell.run('tty'), '/dev/tty\n');

  const names = ['alpha', 'bravo', 'charlie', 'delta', 'echo', 'foxtrot', 'golf', 'hotel'];
  await shell.run(`touch ${names.join(' ')}`);

  // All of the names fit on a single line of the initial 80 column terminal.
  assert.equal(await shell.run('stty size'), '24 80\n');
  let output = await shell.run('ls');
  assert.equal(output.trimEnd().split('\n').length, 1);
  assert.deepEqual(output.trim().split(/\s+/), names);

  // A narrower terminal needs multiple lines.
  await shell.setSize(12, 20);
  assert.equal(await shell.run('stty size'), '12 20\n');
  output = await shell.run('ls');
  assert.ok(output.trimEnd().split('\n').length > 1, `ls output on multiple lines: ${output}`);
  assert.deepEqual(output.trim().split(/\s+/).sort(), names);
}

export async function textPipeline({ shell }) {
  await shell.run('echo -e "apple,12\\ncherry,7\\nbanana,30\\napple,12" > stock.csv');

  assert.equal(await shell.run('sort stock.csv'), 'apple,12\napple,12\nbanana,30\ncherry,7\n');
  assert.equal(await shell.run('sort stock.csv | uniq'), 'apple,12\nbanana,30\ncherry,7\n');
  assert.equal(
    await shell.run('sort stock.csv | uniq -c'),
    '      2 apple,12\n      1 banana,30\n      1 cherry,7\n',
  );

  // Numeric sort on the quantity column.
  assert.equal(
    await shell.run('sort -t, -k2 -n stock.csv'),
    'cherry,7\napple,12\napple,12\nbanana,30\n',
  );

  // Unique names in upper case.
  assert.equal(
    await shell.run('cut -d, -f1 stock.csv | sort -u | tr a-z A-Z'),
    'APPLE\nBANANA\nCHERRY\n',
  );

  assert.equal(await shell.run('wc -l stock.csv'), '4 stock.csv\n');
  assert.equal(await shell.run('wc stock.csv'), ' 4  4 37 stock.csv\n');

  assert.match(
    await shell.run('nl stock.csv'),
    /^\s+1\s+apple,12\n\s+2\s+cherry,7\n\s+3\s+banana,30\n\s+4\s+apple,12\n$/,
  );
}

export async function uname({ shell }) {
  // target_platform is emscripten-wasm32 or emscripten-wasm64.
  const machine = process.env.target_platform.replace('emscripten-', '');
  assert.match(machine, /^wasm(32|64)$/);

  assert.equal(await shell.run('uname -s'), 'Emscripten\n');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('uname -m'), `${machine}\n`);
  assert.match(await shell.run('uname -r'), /^\d+\.\d+\.\d+/);
  assert.match(
    await shell.run('uname -a'),
    new RegExp(`^Emscripten \\S+ \\d+\\.\\d+\\.\\d+\\S* .*\\b${machine}\\b`),
  );
}

export async function version({ shell }) {
  const output = await shell.run('ls --version');
  assert.equal(output.split('\n')[0], `ls (GNU coreutils) ${process.env.PKG_VERSION}`);
  assert.equal(await shell.exitCode(), 0);
}
