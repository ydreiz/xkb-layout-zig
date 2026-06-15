const Layout = @This();

const std = @import("std");

const c = @cImport({
    @cInclude("X11/XKBlib.h");
    @cInclude("X11/Xlib.h");
});

pub const Error = error{
    OpenDisplayFailed,
    ParseXkbStateRecFailed,
    InternAtomFailed,
    WindowPropertyFailed,
    LayoutsNotFound,
};

dpy: *c.Display,
group: u8 = undefined,
property: [*c]u8 = null,

pub fn init() !Layout {
    return .{
        .dpy = c.XOpenDisplay(null) orelse return Error.OpenDisplayFailed,
    };
}

pub fn currentGroup(self: *Layout) !void {
    var state: c.XkbStateRec = undefined;

    self.group = switch (c.XkbGetState(self.dpy, c.XkbUseCoreKbd, &state)) {
        c.Success => @intCast(state.group),
        else => return Error.ParseXkbStateRecFailed,
    };
}

pub fn currentLayouts(self: *Layout) ![]const u8 {
    const atom = c.XInternAtom(self.dpy, "_XKB_RULES_NAMES", c.True);
    if (atom == c.None) {
        return Error.InternAtomFailed;
    }

    if (self.property != null) {
        _ = c.XFree(self.property);
        self.property = null;
    }

    var atype: c.Atom = undefined;
    var aformat: c_int = undefined;
    var @"isize": c_ulong = undefined;
    var bafter: c_ulong = undefined;

    if (c.XGetWindowProperty(
        self.dpy,
        c.DefaultRootWindow(self.dpy),
        atom,
        0,
        1024,
        c.False,
        c.AnyPropertyType,
        &atype,
        &aformat,
        &@"isize",
        &bafter,
        &self.property,
    ) != c.Success or self.property == null) {
        return Error.WindowPropertyFailed;
    }

    const data_len: usize = @intCast(@"isize");
    const data_slice = self.property[0..data_len];

    var null_it = std.mem.splitScalar(u8, data_slice, 0);
    _ = null_it.next();
    _ = null_it.next();

    return null_it.next() orelse return Error.LayoutsNotFound;
}

pub fn currentLayout(self: *Layout, layouts: []const u8) ?[]const u8 {
    var count: usize = 0;
    var layouts_it = std.mem.splitScalar(u8, layouts, ',');

    return blk: {
        while (layouts_it.next()) |token| : (count += 1) {
            if (count == self.group) {
                break :blk token;
            }
        }
        break :blk null;
    };
}

pub fn deinit(self: *Layout) void {
    if (self.property != null) {
        _ = c.XFree(self.property);
        self.property = null;
    }
    _ = c.XCloseDisplay(self.dpy);
}
