const std = @import("std");
const glfw_h = @import("glfw_h");
const TrueType = @import("TrueType");

var color = [4]f32{ 1, 1, 1, 1 };

fn glfwWindow() void {
    std.debug.print("Hello world\n", .{});

    const res = glfw_h.glfwInit();
    if (res != 1) {
        std.debug.print("Failed to initialize glfw {d}\n", .{res});
        return;
    }

    const window_result = glfw_h.glfwCreateWindow(800, 600, "SluTty", null, null);

    const pts = [_]f32{ -0.5, -0.5, 0, 0.5, 0.5 };

    if (window_result) |window| {
        _ = window.glfwSetKeyCallback(inputCallback);
        glfw_h.glfwMakeContextCurrent(window);
        while (window.glfwWindowShouldClose() == 0) {
            // window.glfwShowWindow();
            glfw_h.glClearColor(color[0], color[1], color[2], color[3]);
            glfw_h.glClear(glfw_h.GL_COLOR_BUFFER_BIT);

            glfw_h.glBegin(glfw_h.GL_TRIANGLES);

            glfw_h.glColor3f(1, 0.3, 0.3);
            glfw_h.glVertex2d(-0.3, 0);

            glfw_h.glColor3f(0.3, 1, 0.3);
            glfw_h.glVertex2d(0.3, 0);

            glfw_h.glColor3f(0.3, 0.3, 1);
            glfw_h.glVertex2d(0, 1);

            glfw_h.glEnd();

            glfw_h.glfwSwapBuffers(window);

            _ = pts;
            glfw_h.glDrawArrays(glfw_h.GL_LINES, 0, 5);

            glfw_h.glfwPollEvents();

            // glfw_h.glGenTexture
        }
    } else {
        std.debug.print("Error: Failed to initialize window", .{});
        glfw_h.glfwTerminate();
        return;
    }
}

fn truetype(init: std.process.Init) void {
    const tt = try TrueType.load(@embedFile("JetBrainsMono-Bold.ttf"));
    const scale = tt.scaleForPixelHeight(50 * (1920 / 1080));
    // const example_string = "G";

    var stdout_buf: [1024]u8 = undefined;
    var stdout = std.Io.File.stdout().writer(init.io, &stdout_buf);
    defer stdout.flush() catch {};

    var debug_allocator: std.heap.DebugAllocator(.{}) = .init;
    defer _ = debug_allocator.deinit();

    const allocator = debug_allocator.allocator();

    var stdin_buf: [1024]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &stdin_buf);

    while (true) {
        if (try stdin.interface.takeDelimiter('\n')) |input| {
            const example_string = input;

            var glyph_buf: std.ArrayListUnmanaged(u8) = .empty;
            defer glyph_buf.deinit(allocator);

            const utf_view = try std.unicode.Utf8View.init(example_string);
            var codepoint_view_it = utf_view.iterator();

            while (codepoint_view_it.nextCodepoint()) |codepoint| {
                const glyph = tt.codepointGlyphIndex(codepoint);
                glyph_buf.clearRetainingCapacity();
                const dimes = try tt.glyphBitmap(allocator, &glyph_buf, glyph, scale, scale);

                std.debug.print("Font height x width: {d}x{d}\n", .{ dimes.height, dimes.width });
                for (0..dimes.height) |i| {
                    for (0..dimes.width) |j| {
                        // try stdout.interface.print("{d:>4}", .{glyph_buf.items[i * dimes.width + j]});
                        if (glyph_buf.items[i * dimes.width + j] > 0) {
                            try stdout.interface.print("{s:>4}", .{"*"});
                        } else {
                            try stdout.interface.print("{s:>4}", .{" "});
                        }
                    }
                    _ = try stdout.interface.write("\n");
                }
                try stdout.flush();
            }
        }
    }
}
fn inputCallback(window: ?*glfw_h.GLFWwindow, key: c_int, scancode: c_int, action: c_int, mods: c_int) callconv(.c) void {
    _ = window;
    _ = scancode;
    _ = action;
    _ = mods;
    std.debug.print("{any}\n", .{key});
    switch (key) {
        'r' => color[0] = @mod((color[0] + 0.1), 1),
        'g' => color[1] = @mod((color[1] + 0.1), 1),
        'b' => color[2] = @mod((color[2] + 0.1), 1),
        'a' => color[3] = @mod((color[3] + 0.1), 1),

        'R' => color[0] = @mod((color[0] - 0.1), 1),
        'G' => color[1] = @mod((color[1] - 0.1), 1),
        'B' => color[2] = @mod((color[2] - 0.1), 1),
        'A' => color[3] = @mod((color[3] - 0.1), 1),
        else => {},
    }

    std.debug.print("color: {any}\n", .{color});
}

pub fn main(init: std.process.Init) !void {
    _ = init;
    glfwWindow();
}
