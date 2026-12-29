const std = @import("std");
const glfw_h = @import("glfw_h");
const TrueType = @import("TrueType");

var color = [4]f32{ 0, 0, 0, 1 };

var vertex_shader =
    \\ #version 440 core
    \\ layout (location = 0) in vec3 pos;
    \\ void main() {
    \\     gl_Position = vec4(pos.x, pos.y, pos.z, 1.0);
    \\ }
    \\
;

var fragment_shader =
    \\ #version 440 core
    \\ out vec4 FragColor;
    \\
    \\uint hash(uint x) {
    \\    x += (x << 10u);
    \\    x ^= (x >>  6u);
    \\    x += (x <<  3u);
    \\    x ^= (x >> 11u);
    \\    x += (x << 15u);
    \\    return x;
    \\}
    \\
    \\uint hash(uvec2 v) {
    \\    return hash(v.x ^ hash(v.y));
    \\}
    \\
    \\// Returns a pseudo-random float in [0.0, 1.0]
    \\float random(vec2 f) {
    \\    const uint ieeeMantissa = 0x007FFFFFu;
    \\    const uint ieeeOne      = 0x3F800000u;
    \\
    \\    uint h = hash(floatBitsToUint(f));
    \\    h &= ieeeMantissa;
    \\    h |= ieeeOne;
    \\
    \\    return uintBitsToFloat(h) - 1.0;
    \\}
    \\ void main()
    \\ {
    \\      FragColor = vec4(random(gl_FragCoord.xy), random(gl_FragCoord.xy), random(gl_FragCoord.xy), 1);
    \\ }
;

fn createAndCompileShader(shader_type: glfw_h.GLuint, source: [:0]const u8) glfw_h.GLuint {
    const id = glfw_h.glCreateShader(shader_type);
    const s = [_][*c]const u8{source};
    glfw_h.glShaderSource(id, 1, &s, null);
    glfw_h.glCompileShader(id);

    var success: glfw_h.GLint = undefined;

    glfw_h.glGetShaderiv(id, glfw_h.GL_COMPILE_STATUS, &success);
    if (success == 0) {
        var log_length: glfw_h.GLint = undefined;
        glfw_h.glGetShaderiv(id, glfw_h.GL_INFO_LOG_LENGTH, &log_length);
        if (log_length == 0) {
            std.log.err("Shader compiler error. No info log\n", .{});
        } else {
            var log_buf: [1024]u8 = undefined;
            glfw_h.glGetShaderInfoLog(id, log_length, null, &log_buf);
            const len: usize = @intCast(log_length);
            std.log.err("Shader compiler error:\n{s}\n", .{log_buf[0..len]});
        }
    } else {
        std.log.debug("Shader compiled successfully.\n", .{});
    }

    return id;
}

fn glfwWindow(init: std.process.Init) !void {
    _ = init;

    _ = glfw_h.glfwSetErrorCallback(&onError);

    const res = glfw_h.glfwInit();
    if (res != 1) {
        std.debug.print("Failed to initialize glfw {d}\n", .{res});
        return error.init;
    }

    glfw_h.glfwWindowHint(glfw_h.GLFW_CONTEXT_VERSION_MAJOR, 4);
    glfw_h.glfwWindowHint(glfw_h.GLFW_CONTEXT_VERSION_MINOR, 6);
    glfw_h.glfwWindowHint(glfw_h.GLFW_OPENGL_PROFILE, glfw_h.GLFW_OPENGL_CORE_PROFILE);

    const window_result = glfw_h.glfwCreateWindow(800, 600, "SluTty", null, null);
    defer glfw_h.glfwDestroyWindow(window_result);

    const vertices = [_]f32{
        0,    0.5,  0,
        -0.5, -0.5, 0,
        0.5,  -0.5, 0,
    };

    glfw_h.glfwMakeContextCurrent(window_result);
    glfw_h.glDebugMessageCallback(&glDebugMsg, null);
    glfw_h.glfwSwapInterval(1);

    var vbo: u32 = 0;
    glfw_h.glCreateBuffers(1, &vbo);
    glfw_h.glNamedBufferStorage(vbo, @sizeOf(@TypeOf(vertices)), &vertices, 0);
    defer glfw_h.glDeleteBuffers(1, &vbo);

    var vao: u32 = 0;
    glfw_h.glCreateVertexArrays(1, &vao);
    defer glfw_h.glDeleteVertexArrays(1, &vao);
    glfw_h.glVertexArrayVertexBuffer(vao, 0, vbo, 0, @sizeOf(f32) * 3);
    glfw_h.glVertexArrayBindingDivisor(vao, 0, 0);

    glfw_h.glVertexArrayAttribBinding(vao, 0, 0);
    glfw_h.glVertexArrayAttribFormat(vao, 0, 3, glfw_h.GL_FLOAT, glfw_h.GL_FALSE, 0);
    glfw_h.glEnableVertexArrayAttrib(vao, 0);

    // glfw_h.glBufferData(glfw_h.GL_ARRAY_BUFFER, vertices.len, &vertices, glfw_h.GL_STATIC_DRAW);

    const v_shader_id = createAndCompileShader(glfw_h.GL_VERTEX_SHADER, vertex_shader);
    const f_shader_id = createAndCompileShader(glfw_h.GL_FRAGMENT_SHADER, fragment_shader);
    //
    const shader_program = glfw_h.glCreateProgram();
    glfw_h.glAttachShader(shader_program, v_shader_id);
    glfw_h.glAttachShader(shader_program, f_shader_id);
    glfw_h.glLinkProgram(shader_program);
    //
    glfw_h.glUseProgram(shader_program);
    defer glfw_h.glDeleteProgram(shader_program);

    // glfw_h.glVertexAttribPointer(0, 3, glfw_h.GL_FLOAT, glfw_h.GL_FALSE, 3 * @sizeOf(f32), null);
    // glfw_h.glEnableVertexAttribArray(0);

    glfw_h.glBindVertexArray(vao);

    if (window_result) |window| {
        _ = window.glfwSetKeyCallback(inputCallback);
        _ = window.glfwSetWindowCloseCallback(windowCloseCallback);
        glfw_h.glfwMakeContextCurrent(window);
        std.log.info("GL Version: {s}\n", .{glfw_h.glGetString(glfw_h.GL_VERSION)});

        glfw_h.glClearColor(color[0], color[1], color[2], color[3]);
        while (window.glfwWindowShouldClose() == glfw_h.GLFW_FALSE) {
            // window.glfwShowWindow();
            glfw_h.glClear(glfw_h.GL_COLOR_BUFFER_BIT);
            glfw_h.glDrawArrays(glfw_h.GL_TRIANGLES, 0, 3);
            glfw_h.glfwSwapBuffers(window);
            glfw_h.glfwPollEvents();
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

fn windowCloseCallback(window: ?*glfw_h.GLFWwindow) callconv(.c) void {
    _ = window;
    std.log.debug("Window closed", .{});
}

fn onError(error_code: c_int, description: [*c]const u8) callconv(.c) void {
    // std.debug.print("Error: {d}: {s}\n", .{ error_code, description });
    std.log.err("{d}: {s}\n", .{ error_code, description });
}

fn glDebugMsg(
    source: glfw_h.GLenum,
    @"type": glfw_h.GLenum,
    id: glfw_h.GLuint,
    severity: glfw_h.GLenum,
    length: glfw_h.GLsizei,
    message: [*c]const glfw_h.GLchar,
    userParam: ?*const anyopaque,
) callconv(.c) void {
    _ = userParam;
    _ = @"type";
    std.log.debug("source: {d}, id: {d}, severity: {d}, length: {d}, msg: {s}\n", .{
        source,
        id,
        severity,
        length,
        message,
    });
}

pub fn main(init: std.process.Init) !void {
    try glfwWindow(init);
}
