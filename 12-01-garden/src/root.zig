//! By convention, root.zig is the root source file when making a package.
const std = @import("std");
const Io = std.Io;
const NDArray = @import("ndarray").NDArray;

pub fn operate(allocator:std.mem.Allocator, stdout:std.File.Writer, input:NDArray) !void {
	_ = allocator;
    _ = stdout;
    _ = input;
}
