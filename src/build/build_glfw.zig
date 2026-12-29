const std = @import("std");

pub fn build(
    b: *std.Build,
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.Optimize,
) struct { lib: *std.Build.Step.Compile, c_translate: *std.Build.Module } {
    const dep = b.dependency("glfw", .{});

    const mod = b.addModule("glfw", .{
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });

    mod.addIncludePath(dep.path("include"));
    mod.addCSourceFiles(.{
        .root = dep.path("src"),
        .files = &.{
            "context.c",
            "init.c",
            "input.c",
            "monitor.c",
            "platform.c",
            "vulkan.c",
            "window.c",
            "egl_context.c",
            "osmesa_context.c",
            "null_init.c",
            "null_monitor.c",
            "null_window.c",
            "null_joystick.c",
            "posix_module.c",
            "posix_time.c",
            "posix_thread.c",
            "x11_init.c",
            "x11_monitor.c",
            "x11_window.c",
            "xkb_unicode.c",
            "glx_context.c",
            "linux_joystick.c",
            "posix_poll.c",
        },
        .flags = &.{ "-std=c99", "-D_GLFW_X11", "-D_DEFAULT_SOURCE" },
    });

    const glfw_h = b.addTranslateC(.{
        .root_source_file = dep.path("include/GLFW/glfw3.h"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });

    glfw_h.defineCMacro("GLFW_INCLUDE_GLCOREARB", null);
    glfw_h.defineCMacro("GL_GLEXT_PROTOTYPES", null);

    return .{
        .lib = b.addLibrary(.{ .name = "glfw", .linkage = .static, .root_module = mod }),
        .c_translate = glfw_h.createModule(),
    };
}
