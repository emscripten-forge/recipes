% Run by xeus-tester inside the wasm kernel (node and browser).
% Anything written to stderr (e.g. a failing assert or a warning) fails the test.

% core language
assert(1 + 1 == 2);
assert(strcmp(sprintf("%d-%s", 3, "x"), "3-x"));
assert(floor(2.7) == 2);
assert(mod(7, 2) == 1 && 2 ^ 10 == 1024);
assert(strcmp(upper("abc"), "ABC") && length("hello") == 5);

squares = (1:10) .^ 2;
assert(numel(squares) == 10 && squares(10) == 100);
assert(sort(squares, "descend")(1) == 100);

% matrices and linear algebra
A = [4 3; 6 3];
assert(A * inv(A), eye(2), 1e-12);
assert(det(A), -6, 1e-12);
assert(A \ [7; 9], [1; 1], 1e-12);
assert(sum(magic(4)(:)) == 136);

% anonymous functions, cell arrays, structs, error handling
add = @(a, b) a + b;
assert(add(1, 2) == 3);
assert(cellfun(@numel, {"a", "bb", "ccc"}), [1 2 3]);
s = struct("x", 1, "name", "point");
s.x += 2;
assert(s.x == 3 && isfield(s, "name"));

try
  error("boom");
catch err
  assert(strcmp(err.message, "boom"));
end

% standard functions
assert(time() > 0);
assert(strfind("hello world", "wor") == 7);
assert(strcmp(regexprep("hello", "l+", "L"), "heLo"));

% file io on the virtual filesystem
f = fopen("xoctave_test.txt", "w");
assert(f >= 0);
fputs(f, "hello\nworld\n");
fclose(f);
f = fopen("xoctave_test.txt", "r");
assert(strcmp(fgetl(f), "hello") && strcmp(fgetl(f), "world"));
fclose(f);
assert(unlink("xoctave_test.txt") == 0);

disp("xeus-octave core test passed");
