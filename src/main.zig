const std = @import("std");

const sdl = @import("sdl3");
const gl = @import("gl");

const opengl_zig = @import("opengl_zig");

const width = 1080;
const height = 940;

var window: *sdl.SDL_Window = undefined;
var gl_context: sdl.SDL_GLContext = null;
var procs: gl.ProcTable = undefined;

const vertex_shader_code =
    \\#version 460 core
    \\
    \\layout (location = 0) in vec3 aPos;
    \\
    \\void main() {
    \\    gl_Position = vec4(aPos.x, aPos.y, aPos.z, 1.0);
    \\}
;

const fragment_shader_code =
    \\#version 330 core
    \\out vec4 FragColor;
    \\void main()
    \\{
    \\    FragColor = vec4(1.0f, 0.5f, 0.2f, 1.0f);
    \\}
;
fn init() !void {
    try errify(sdl.SDL_Init(sdl.SDL_INIT_VIDEO));

    try errify(sdl.SDL_GL_SetAttribute(sdl.SDL_GL_CONTEXT_MAJOR_VERSION, gl.info.version_major));
    try errify(sdl.SDL_GL_SetAttribute(sdl.SDL_GL_CONTEXT_MINOR_VERSION, gl.info.version_minor));
    try errify(sdl.SDL_GL_SetAttribute(
        sdl.SDL_GL_CONTEXT_PROFILE_MASK,
        switch (gl.info.api) {
            .gl => if (gl.info.profile) |profile| switch (profile) {
                .core => sdl.SDL_GL_CONTEXT_PROFILE_CORE,
                .compatibility => sdl.SDL_GL_CONTEXT_PROFILE_COMPATIBILITY,
                else => comptime unreachable,
            } else 0,
            .gles, .glsc => sdl.SDL_GL_CONTEXT_PROFILE_ES,
        },
    ));

    try errify(sdl.SDL_GL_SetAttribute(
        sdl.SDL_GL_CONTEXT_FLAGS,
        if (gl.info.api == .gl and gl.info.version_major >= 3) sdl.SDL_GL_CONTEXT_FORWARD_COMPATIBLE_FLAG else 0,
    ));

    const maybe_window = sdl.SDL_CreateWindow("TEST", width, height, sdl.SDL_WINDOW_OPENGL | sdl.SDL_WINDOW_FULLSCREEN);

    if (maybe_window) |zeker_window| {
        window = zeker_window;
    } else {
        return error.NoWindow;
    }

    gl_context = sdl.SDL_GL_CreateContext(window) orelse return error.NoContext;
}

fn errify(to_err: bool) !void {
    if (to_err) return;

    return error.FAILED;
}

pub fn main(_: std.process.Init) !void {
    try init();
    defer {
        _ = sdl.SDL_GL_DestroyContext(gl_context);
        sdl.SDL_DestroyWindow(window);
        sdl.SDL_Quit();
    }

    try errify(procs.init(sdl.SDL_GL_GetProcAddress));
    gl.makeProcTableCurrent(&procs);

    const vertex_shader = gl.CreateShader(gl.VERTEX_SHADER);
    gl.ShaderSource(vertex_shader, 1, @ptrCast(&vertex_shader_code), null);
    gl.CompileShader(vertex_shader);

    var success: [1]c_int = undefined;

    gl.GetShaderiv(vertex_shader, gl.COMPILE_STATUS, &success);
    if (success[0] == 0) {
        var infolog: [512]u8 = undefined;
        gl.GetShaderInfoLog(vertex_shader, 512, null, &infolog);
        std.debug.print("{s}\n", .{infolog});

        return error.SHADER_COMPILATION;
    }

    const fragment_shader = gl.CreateShader(gl.FRAGMENT_SHADER);
    gl.ShaderSource(fragment_shader, 1, @ptrCast(&fragment_shader_code), null);
    gl.CompileShader(fragment_shader);

    gl.GetShaderiv(fragment_shader, gl.COMPILE_STATUS, &success);
    if (success[0] == 0) {
        var infolog: [512]u8 = undefined;
        gl.GetShaderInfoLog(fragment_shader, 512, null, &infolog);
        std.debug.print("{s}\n", .{infolog});

        return error.SHADER_COMPILATION;
    }

    const shader_program = gl.CreateProgram();
    gl.AttachShader(shader_program, vertex_shader);
    gl.AttachShader(shader_program, fragment_shader);
    gl.LinkProgram(shader_program);

    gl.GetProgramiv(shader_program, gl.LINK_STATUS, &success);
    if (success[0] == 0) {
        var infolog: [512]u8 = undefined;
        gl.GetProgramInfoLog(shader_program, 512, null, &infolog);
        std.debug.print("{s}\n", .{infolog});

        return error.SHADER_COMPILATION;
    }
    gl.DeleteShader(vertex_shader);
    gl.DeleteShader(fragment_shader);

    const vertices = [9]f32{ -0.5, -0.5, 0.0, 0.5, -0.5, 0.0, 0.0, 0.5, 0.0 };
    var vbo: u32 = undefined;
    var vao: u32 = undefined;
    gl.GenVertexArrays(1, @ptrCast(&vao));
    gl.GenBuffers(1, @ptrCast(&vbo));
    gl.BindVertexArray(vao);

    gl.BindBuffer(gl.ARRAY_BUFFER, vbo);
    gl.BufferData(gl.ARRAY_BUFFER, vertices.len * @sizeOf(f32), &vertices, gl.STATIC_DRAW);

    gl.VertexAttribPointer(0, 3, gl.FLOAT, gl.FALSE, 3 * @sizeOf(f32), 0);
    gl.EnableVertexAttribArray(0);

    var should_close = false;
    while (!should_close) {
        var event: sdl.SDL_Event = undefined;
        while (sdl.SDL_PollEvent(&event)) {
            switch (event.type) {
                sdl.SDL_EVENT_WINDOW_CLOSE_REQUESTED, sdl.SDL_EVENT_QUIT => {
                    should_close = true;
                },
                else => {},
            }
        }

        gl.ClearColor(0.2, 0.3, 0.3, 1.0);
        gl.Clear(gl.COLOR_BUFFER_BIT);

        gl.UseProgram(shader_program);
        gl.DrawArrays(gl.TRIANGLES, 0, 3);

        try errify(sdl.SDL_GL_SwapWindow(window));
    }
}
