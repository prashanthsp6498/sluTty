const std = @import("std");
const build_glfw = @import("src/build/build_glfw.zig");
const truetype = @import("src/build/truetype.zig");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    if (target.result.os.tag != .linux) {
        // const os_name = @tagName(target.result.os.tag);
        // @compileError(os_name ++ " : this platform not supported");
        const fail_step = b.addFail("Unsupported: Only linux build supported");
        b.getInstallStep().dependOn(&fail_step.step);
        return;
    }

    const glfw_lib = build_glfw.build(b, target, optimize);
    const tt = truetype.build(b, target, optimize);

    const mod = b.addModule("slutty", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
    });

    const exe = b.addExecutable(.{
        .name = "slutty",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "slutty", .module = mod },
                .{ .name = "glfw", .module = glfw_lib.lib.root_module },
                .{ .name = "glfw_h", .module = glfw_lib.c_translate },
                .{ .name = "TrueType", .module = tt },
            },
        }),
    });

    exe.root_module.linkSystemLibrary("Gl", .{});

    b.installArtifact(exe);

    const check_step = b.step("check", "For lsp stuff");
    check_step.dependOn(&exe.step);

    const run_step = b.step("run", "Run the app");

    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);

    run_cmd.step.dependOn(b.getInstallStep());

    run_cmd.addPassthruArgs();

    const mod_tests = b.addTest(.{
        .root_module = mod,
    });

    const run_mod_tests = b.addRunArtifact(mod_tests);

    const exe_tests = b.addTest(.{
        .root_module = exe.root_module,
    });

    const run_exe_tests = b.addRunArtifact(exe_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_mod_tests.step);
    test_step.dependOn(&run_exe_tests.step);
}
