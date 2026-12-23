const std = @import("std");
const glfw_h = @import("glfw_h");
const TrueType = @import("TrueType");

fn glfwWindow() void {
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

pub fn main(init: std.process.Init) !void {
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
