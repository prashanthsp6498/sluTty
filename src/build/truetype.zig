const std = @import("std");

pub fn build(
    b: *std.Build,
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.Optimize,
) *std.Build.Module {
    const dep = b.dependency("truetype", .{
        .target = target,
        .optimize = optimize,
    });

    return dep.module("TrueType");
}
