// The lua-static package contains the lua interpreter and the luac compiler. Lua code is passed
// to the shell in single quotes so that it reaches lua unchanged.

import assert from 'node:assert/strict';
import { setTimeout as delay } from 'node:timers/promises';

const END_OF_INPUT = '\x04'; // Ctrl-D
const ENTER = '\r';

export async function arithmetic({ shell }) {
  // Integers and floats are different subtypes of number.
  assert.equal(await shell.run("lua -e 'print(6 * 7)'"), '42\n');
  assert.equal(await shell.run("lua -e 'print(7 / 2)'"), '3.5\n');
  assert.equal(await shell.run("lua -e 'print(7 // 2)'"), '3\n');
  assert.equal(await shell.run("lua -e 'print(2 ^ 10)'"), '1024.0\n');
  assert.equal(
    await shell.run(`lua -e 'print(math.type(3) .. " " .. math.type(3.0))'`),
    'integer float\n',
  );
  assert.equal(await shell.exitCode(), 0);
}

// The following test needs a fix in cockle > 1.10.1
// export async function compile({ shell }) {
//   await shell.run(`echo 'print("compiled " .. 3 * 4)' > twelve.lua`);
//   // Compile to bytecode, which lua can run in the same way as source code.
//   assert.equal(await shell.run('luac -o twelve.luac twelve.lua'), '');
//   assert.equal(await shell.exitCode(), 0);
//   assert.equal(await shell.run('lua twelve.luac'), 'compiled 12\n');
//   assert.equal(await shell.exitCode(), 0);
// }

export async function compileList({ shell }) {
  await shell.run(`echo 'print("compiled " .. 3 * 4)' > twelve.lua`);
  // List the bytecode instructions without writing an output file.
  assert.match(
    await shell.run('luac -l -p twelve.lua'),
    /^\s*main <twelve\.lua:0,0> \(\d+ instructions/,
  );
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('ls -1'), 'twelve.lua\n');
}

export async function errorMessage({ shell }) {
  assert.match(
    await shell.run(`lua -e 'error("out of cheese")'`),
    /^lua: \(command line\):1: out of cheese\nstack traceback:\n/,
  );
  assert.equal(await shell.exitCode(), 1);
}

export async function exitCode({ shell }) {
  assert.equal(await shell.run("lua -e 'os.exit(3)'"), '');
  assert.equal(await shell.exitCode(), 3);
}

export async function files({ shell }) {
  // Write a file using lua and read it using cat.
  await shell.run(
    `lua -e 'local f = assert(io.open("planets.txt", "w")) ` +
      `f:write("mars\\n", "venus\\n") f:close()'`,
  );
  assert.equal(await shell.exitCode(), 0);
  assert.equal(await shell.run('cat planets.txt'), 'mars\nvenus\n');
  // Read the same file using lua.
  assert.equal(
    await shell.run(`lua -e 'for line in io.lines("planets.txt") do print(line:upper()) end'`),
    'MARS\nVENUS\n',
  );
  // Opening a file that does not exist returns nil rather than raising an error.
  assert.equal(await shell.run(`lua -e 'print(io.open("pluto.txt") == nil)'`), 'true\n');
}

export async function interactive({ shell }) {
  // Without a script lua reads and runs one line at a time, showing the result of an expression.
  const cmd = shell.run('lua');
  await shell.waitForOutput('PUC-Rio');
  await delay(100);
  await shell.stdin(`colour = "teal"${ENTER}`);
  await shell.stdin(`print(colour:upper())${ENTER}`);
  await shell.waitForOutput('TEAL');
  await shell.stdin(`#colour + 100${ENTER}`);
  await shell.waitForOutput('104');
  await shell.stdin(END_OF_INPUT);
  assert.match(await cmd, new RegExp(`^Lua ${process.env.PKG_VERSION.replaceAll('.', '\\.')} `));
  assert.equal(await shell.exitCode(), 0);
}

export async function module({ shell }) {
  await shell.run(
    `echo -e 'local M = {}\\nfunction M.double(x) return 2 * x end\\nreturn M' > sums.lua`,
  );
  await shell.run(`echo -e 'local sums = require("sums")\\nprint(sums.double(21))' > main.lua`);
  // The module is found in the current directory.
  assert.equal(await shell.run('lua main.lua'), '42\n');
  assert.equal(await shell.exitCode(), 0);
  assert.match(
    await shell.run(`lua -e 'require("missing")'`),
    /^lua: \(command line\):1: module 'missing' not found:/,
  );
  assert.equal(await shell.exitCode(), 1);
}

export async function script({ shell }) {
  await shell.run(
    `echo -e 'local function factorial(n)\\n` +
      `  if n < 2 then return 1 end\\n` +
      `  return n * factorial(n - 1)\\n` +
      `end\\n` +
      `for i = 1, 5 do print(i .. "! = " .. factorial(i)) end' > factorial.lua`,
  );
  assert.equal(
    await shell.run('lua factorial.lua'),
    '1! = 1\n2! = 2\n3! = 6\n4! = 24\n5! = 120\n',
  );
  assert.equal(await shell.exitCode(), 0);
}

export async function scriptArguments({ shell }) {
  await shell.run(
    `echo 'print(#arg .. " arguments: " .. arg[1] .. " then " .. arg[2])' > args.lua`,
  );
  assert.equal(await shell.run('lua args.lua north south'), '2 arguments: north then south\n');
  assert.equal(await shell.exitCode(), 0);
}

export async function stdin({ shell }) {
  await shell.run(`echo 'print("read " .. 5 + 6)' > eleven.lua`);
  assert.equal(await shell.run('cat eleven.lua | lua -'), 'read 11\n');
  assert.equal(await shell.exitCode(), 0);
  assert.equal(
    await shell.run(
      `echo -e "oak\\nelm" | lua -e 'for line in io.lines() do print(#line .. " " .. line) end'`,
    ),
    '3 oak\n3 elm\n',
  );
}

export async function strings({ shell }) {
  assert.equal(
    await shell.run(`lua -e 'print(string.format("%5.2f|%03d|%s", 3.14159, 7, "pi"))'`),
    ' 3.14|007|pi\n',
  );
  assert.equal(
    await shell.run(
      `lua -e 'local t = {} for w in string.gmatch("the quick brown fox", "%a+") do ` +
        `t[#t + 1] = w:upper() end print(table.concat(t, "-"))'`,
    ),
    'THE-QUICK-BROWN-FOX\n',
  );
  assert.equal(await shell.run(`lua -e 'print(("lua"):rep(3, " "))'`), 'lua lua lua\n');
}

export async function syntaxError({ shell }) {
  await shell.run(`echo 'print("unfinished" +)' > broken.lua`);
  assert.equal(
    await shell.run('lua broken.lua'),
    "lua: broken.lua:1: unexpected symbol near ')'\n",
  );
  assert.equal(await shell.exitCode(), 1);
  // luac can check the syntax of a script without writing an output file.
  assert.equal(
    await shell.run('luac -p broken.lua'),
    "luac: broken.lua:1: unexpected symbol near ')'\n",
  );
  assert.equal(await shell.exitCode(), 1);
}

export async function tables({ shell }) {
  assert.equal(
    await shell.run(
      `lua -e 'local t = {"pear", "apple", "fig"} table.sort(t) print(table.concat(t, ","))'`,
    ),
    'apple,fig,pear\n',
  );
  assert.equal(
    await shell.run(
      `lua -e 'local t = {10, 20} table.insert(t, 30) table.remove(t, 1) ` +
        `print(#t .. " " .. t[1] .. " " .. t[2])'`,
    ),
    '2 20 30\n',
  );
}

export async function terminalInput({ shell }) {
  // Lines typed in the terminal are echoed, and are read by lua as a script until the end of
  // input.
  const cmd = shell.run('lua -');
  await delay(100);
  await shell.stdin(`local n = 8${ENTER}print("typed " .. n * n)${ENTER}${END_OF_INPUT}`);
  assert.match(await cmd, /^local n = 8\nprint\("typed " \.\. n \* n\)\ntyped 64\n$/);
  assert.equal(await shell.exitCode(), 0);
}

export async function version({ shell }) {
  const pattern = new RegExp(`^Lua ${process.env.PKG_VERSION.replaceAll('.', '\\.')}  Copyright `);
  assert.match(await shell.run('lua -v'), pattern);
  assert.equal(await shell.exitCode(), 0);
  assert.match(await shell.run('luac -v'), pattern);
  assert.equal(await shell.exitCode(), 0);
}
