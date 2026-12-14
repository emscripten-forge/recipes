const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const mod = b.createModule(.{
        .root_source_file = b.path("lib.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    // Needs Emscripten's libc headers, see --search-prefix in test_toolchain.sh.
    mod.addCSourceFile(.{ .file = b.path("c_part.c") });
    b.installArtifact(b.addLibrary(.{ .name = "zigtest", .linkage = .static, .root_module = mod }));
}
