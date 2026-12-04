-- Run by xeus-tester inside the wasm kernel (node and browser).
-- Anything written to stderr (e.g. a failing assert) fails the test.

-- json
assert(ilua.json.encode({key = "value"}) == '{"key":"value"}')
assert(ilua.json.encode(true) == "true")
local decoded = ilua.json.decode('{"a": [1, 2, {"b": true}], "c": null, "d": 1.5, "e": "s"}')
assert(#decoded.a == 3 and decoded.a[1] == 1 and decoded.a[3].b == true)
assert(decoded.c == nil and decoded.d == 1.5 and decoded.e == "s")
assert(#ilua.json.decode(ilua.json.encode({1, 2, 3})) == 3)
assert(not pcall(ilua.json.decode, "{not json"))
local cyclic = {}
cyclic.self = cyclic
assert(not pcall(ilua.json.encode, cyclic))

-- display
ilua.display.display(ilua.display.html("<b>hello</b>"))
ilua.display.display(ilua.display.markdown("**hello**"), ilua.display.plain_text("hello"))
ilua.display.display_data(ilua.display.json({key = "value"}), {display_id = "id1"}, {})
ilua.display.update_display_data(ilua.display.latex("x^2"), {display_id = "id1"}, {})
ilua.display.display({1, 2, 3})
ilua.display.clear_output(false)

-- a custom mime bundle
local custom = {
    mime_bundle_repr = function()
        return {["text/plain"] = "custom", ["text/html"] = "<i>custom</i>"}
    end
}
ilua.display.display(custom)

-- time
local t0 = ilua.time.now()
ilua.time.sleep_ms(20)
assert(ilua.time.time_delta_ms(t0, ilua.time.now()) >= 15)
assert(ilua.time.duration_ms(function() end) >= 0)
-- scheduling needs to yield to the browser, which the wasm kernel cannot do
local ok, err = pcall(ilua.time.scheduled_ms, 2, 1, function() end)
assert(not ok and err:find("not supported in the browser"))
assert(not pcall(ilua.time.scheduled_fps, 2, 24, function() end))

print("xeus-lua ilua test passed")
