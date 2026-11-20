const std = @import("std");

const sdl = @import("sdl3");
const gl = @import("gl");

const opengl_zig = @import("opengl_zig");

const width = 1080;
const height = 940;

var window: *sdl.SDL_Window = undefined;
var gl_context: sdl.SDL_GLContext = null;
var procs: gl.ProcTable = undefined;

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

        try errify(sdl.SDL_GL_SwapWindow(window));
    }
}
