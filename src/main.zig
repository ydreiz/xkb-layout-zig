const std = @import("std");
const Layout = @import("layout.zig");

pub fn main(init: std.process.Init) !void {
    var layout = Layout.init() catch |err| {
        std.log.err("X11: failed to initialize display layout: {s}", .{@errorName(err)});
        std.process.exit(1);
    };
    defer layout.deinit();

    layout.currentGroup() catch |err| {
        std.log.err("XKB: failed to determine current group state: {s}", .{@errorName(err)});
        std.process.exit(1);
    };

    const layouts = layout.currentLayouts() catch |err| {
        std.log.err("X11: failed to fetch layout properties: {s}", .{@errorName(err)});
        std.process.exit(1);
    };

    const current_layout = layout.currentLayout(layouts) orelse {
        std.log.err("X11: current layout string not found in properties", .{});
        std.process.exit(1);
    };

    var stdout_file = std.Io.File.stdout();
    var stdout_writer = stdout_file.writer(init.io, &.{});
    try stdout_writer.interface.print("{s}\n", .{current_layout});
}
