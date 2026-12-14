const std = @import("std");

export fn zig_add(a: i32, b: i32) i32 {
    return a + b;
}

// std.debug.print reaches poll(), whose nfds_t Zig declares as usize while
// Emscripten keeps it 32-bit on wasm64: loading fails without the activation fix.
export fn zig_log(n: i32) void {
    std.debug.print("zig says {d}\n", .{n});
}

// The libc heap is shared with the embedding Emscripten runtime.
export fn zig_alloc_roundtrip() i32 {
    const buf = std.heap.c_allocator.alloc(u8, 64) catch return -1;
    defer std.heap.c_allocator.free(buf);
    @memset(buf, 7);
    return buf[63];
}

extern fn c_strlen(s: [*:0]const u8) c_int;

export fn zig_c_roundtrip() i32 {
    return c_strlen("hello");
}
