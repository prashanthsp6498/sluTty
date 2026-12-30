const std = @import("std");
const glfw_h = @import("glfw_h");

var color = [4]f32{ 0, 0, 0, 1 };

var vertex_shader = @embedFile("shaders/main.vert");
var fragment_shader = @embedFile("shaders/main.frag");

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

pub fn glfwWindow(init: std.process.Init) !void {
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
