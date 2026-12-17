-- Run by xeus-tester inside the wasm kernel (node and browser).
-- Anything written to stderr (e.g. a failing assert) fails the test.

-- core language
assert(1 + 1 == 2)
assert(string.format("%d-%s", 3, "x") == "3-x")
assert(math.floor(2.7) == 2)
assert(math.maxinteger == 9223372036854775807)
assert(7 // 2 == 3 and 7 % 2 == 1 and 2 ^ 10 == 1024)
assert(("abc"):upper() == "ABC" and #"hello" == 5)
assert(select("#", table.unpack({1, 2, 3})) == 3)

local squares = {}
for i = 1, 10 do
    squares[#squares + 1] = i * i
end
assert(#squares == 10 and squares[10] == 100)
table.sort(squares, function(a, b) return a > b end)
assert(squares[1] == 100)

-- closures, metatables, coroutines, error handling
local function counter()
    local n = 0
    return function()
        n = n + 1
        return n
    end
end
local next_value = counter()
assert(next_value() == 1 and next_value() == 2)

local Point = {}
Point.__index = Point
Point.__add = function(a, b) return setmetatable({x = a.x + b.x}, Point) end
local p = setmetatable({x = 1}, Point) + setmetatable({x = 2}, Point)
assert(p.x == 3)

local co = coroutine.wrap(function()
    coroutine.yield(1)
    coroutine.yield(2)
end)
assert(co() == 1 and co() == 2)

local ok, err = pcall(error, "boom")
assert(not ok and err == "boom")

-- standard libraries
assert(type(os.time()) == "number")
assert(string.find("hello world", "wor") == 7)
assert(utf8.len("héllo") == 5)

-- file io on the virtual filesystem
local f = assert(io.open("xlua_test.txt", "w"))
f:write("hello\nworld\n")
f:close()
f = assert(io.open("xlua_test.txt", "r"))
assert(f:read("l") == "hello" and f:read("l") == "world")
f:close()
local lines = {}
for line in io.lines("xlua_test.txt") do
    lines[#lines + 1] = line
end
assert(#lines == 2)
assert(os.remove("xlua_test.txt"))

-- output
ilua.config.printer = "print"
print("printed", 1, true)
io.write("written\n")
io.stdout:write("to stdout\n")
ilua.config.printer = "pprint"
print({a = 1, nested = {1, 2, 3}})

print("xeus-lua core test passed")
