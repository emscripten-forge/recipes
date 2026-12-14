-- Run by xeus-tester inside the wasm kernel (node and browser).
-- Anything written to stderr (e.g. a failing assert) fails the test.

-- comms
local comm = ilua.comm.open("some_target", {a = 1, list = {1, 2}})
assert(type(comm.id) == "string" and ilua.comm.detail.comms[comm.id] == comm)
comm:send({b = 2}, {meta = true}, {"binary\0data"})
comm:close()
assert(ilua.comm.detail.comms[comm.id] == nil)
assert(not pcall(function() comm:send({}) end))
ilua.comm.register_target("frontend_target", function(new_comm, data) end)

-- controls
local slider = ilua.widgets.slider({min = 0, max = 10, value = 3})
assert(slider.value == 3 and slider.min == 0 and slider.max == 10)
local seen = {}
slider:observe("value", function(value) seen[#seen + 1] = value end)
slider.value = 7
assert(slider.value == 7 and seen[1] == 7)
slider:display()

local button = ilua.widgets.button({description = "click"})
local clicks = 0
button:on_click(function() clicks = clicks + 1 end)
-- what the frontend sends when the button is clicked
button:_handle_msg({method = "custom", content = {event = "click"}}, {})
assert(clicks == 1)
-- a state change from the frontend
slider:_handle_msg({method = "update", state = {value = 5}, buffer_paths = {}}, {})
assert(slider.value == 5 and seen[2] == 5)

local box = ilua.widgets.vbox({children = {slider}})
box:add(button, ilua.widgets.label({value = "label"}))
assert(#box.children == 3)
ilua.widgets.link(slider, "value", ilua.widgets.progress(), "value")

local dropdown = ilua.widgets.dropdown({options = {"x", "y", "z"}, index = 1})
assert(dropdown:selected() == "y")

local image = ilua.widgets.image({value = "\137PNG\0\1"})
assert(#image.value.data == 6)

local output = ilua.widgets.output()
output:captured(function() print("captured") end)
assert(output.msg_id == "")

-- anywidget
assert(not pcall(ilua.widgets.anywidget, {count = 1}))
local any = ilua.widgets.anywidget({
    esm = "export default { render({ model, el }) { el.textContent = model.get('count'); } }",
    css = ".counter { color: red; }",
    count = 1,
})
assert(any._esm ~= nil and any._css ~= nil and any.count == 1)
any.count = any.count + 1
assert(any.count == 2)
any:send({hello = "frontend"})
any:display()
any:close()

print("xeus-lua widgets test passed")
