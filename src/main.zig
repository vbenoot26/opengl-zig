const std = @import("std");

const sdl = @import("sdl3");
const gl = @import("gl");

const opengl_zig = @import("opengl_zig");

const width = 1080;
const height = 940;

var window: ?*sdl.SDL_Window = undefined;
var renderer: ?*sdl.SDL_Renderer = undefined;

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

    try errify(sdl.SDL_CreateWindowAndRenderer("TEST", width, height, sdl.SDL_WINDOW_OPENGL | sdl.SDL_WINDOW_RESIZABLE, &window, &renderer));

    try errify(sdl.SDL_SetRenderLogicalPresentation(renderer, width, height, sdl.SDL_LOGICAL_PRESENTATION_LETTERBOX));
}

fn errify(to_err: bool) !void {
    if (to_err) return;

    return error.FAILED;
}

pub fn main(_: std.process.Init) !void {
    try init();

    std.debug.print("Hello world!", .{});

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

            try errify(sdl.SDL_RenderClear(renderer));

            var one: f64 = 1.0;
            try errify(sdl.SDL_GetRenderDrawColorFloat(renderer, @ptrCast(&one), @ptrCast(&one), @ptrCast(&one), @ptrCast(&one)));

            try errify(sdl.SDL_RenderPresent(renderer));
        }
    }
}
