const Editor = @import("Editor.zig");
const Platformer = @import("Platformer.zig");
const rlzig = @import("root.zig");
const std = @import("std");
const rl: type = rlzig.rl;
const rgui: type = rlzig.rgui;

const allocator = std.heap.page_allocator;
var editor: Editor = undefined;
var platformer: Platformer = undefined;
var printBuffer: [0x200]u8 = undefined;

pub fn _main() !void {
    rl.initWindow(1920, 1080, "domino!!!");
    defer rl.closeWindow();

    const domino_texture: rl.Texture2D = try .init("domino.png");
    defer domino_texture.unload();

    while (!rl.windowShouldClose()) {
        rl.beginDrawing();
        domino_texture.drawPro(.{.x = 0, .y = 0, .width = 16, .height = 32},
                               .{.x = 40, .y = 40, .width = 40, .height = 80},
                               .{.x = 20, .y = 40},
                               -90,
                               .white);
        rl.endDrawing();
    }
}

pub fn main() !void {
    rl.setTraceLogLevel(.warning);
    rl.setExitKey(.null);
    rl.setTargetFPS(60);
    rl.initWindow(800, 600, "rlzig!");
    defer rl.closeWindow();
    rl.setWindowPosition(80, 80);

    {
        const m = rl.getCurrentMonitor();
        var x = @Vector(2, i32){ rl.getMonitorWidth(m), rl.getMonitorHeight(m) };
        x *= [_]i32{4} ** 2;
        x /= [_]i32{5} ** 2;
        rl.traceLog(.info, "calculated resolution: %dx%d\n", .{ x[0], x[1] });
        rl.setWindowSize(x[0], x[1]);
    }

    try editor.init(allocator);
    defer editor.deinit();
    try platformer.init(allocator, editor.map.items, editor.materials.items,
        &printBuffer);
    defer platformer.deinit();

    rgui.setStyle(.default, .{ .default = .text_size }, 21);
    var mode: enum(u2) { platformer, editor } = .editor;

    while (!rl.windowShouldClose()) {
        if (rl.isKeyPressed(.tab)) {
            const len: usize =
                comptime @typeInfo(@TypeOf(mode)).@"enum".fields.len;
            mode = @enumFromInt((@intFromEnum(mode) +% 1) % len);
            if (mode == .platformer) {
                platformer.map = editor.map.items;
                platformer.prop_materials = editor.materials.items;
            }
        }

        rl.clearBackground(.black);
        rl.beginDrawing();
        rl.drawFPS(30, 400);

        if (mode == .editor) try editor.draw(&platformer.player)
        else {
            platformer.draw();
            platformer.debugDraw();
        }

        const delta = rl.getFrameTime();
        if (mode == .editor) try editor.update(delta) else try platformer.update(delta);
        rl.endDrawing();
    }
}
