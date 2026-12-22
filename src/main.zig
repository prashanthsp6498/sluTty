const std = @import("std");
const glfw_h = @import("glfw_h");

pub fn main(init: std.process.Init) !void {
    _ = init;

    std.debug.print("Hello world\n", .{});

    const res = glfw_h.glfwInit();
    if (res != 1) {
        std.debug.print("Failed to initialize glfw {d}\n", .{res});
        return;
    }

    const window_result = glfw_h.glfwCreateWindow(800, 600, "SluTty", null, null);

    if (window_result) |window| {
        while (window.glfwWindowShouldClose() == 0) {
            // window.glfwShowWindow();
            glfw_h.glfwSwapBuffers(window);
            glfw_h.glfwPollEvents();
        }
    } else {
        std.debug.print("Error: Failed to initialize window", .{});
        return;
    }
}
