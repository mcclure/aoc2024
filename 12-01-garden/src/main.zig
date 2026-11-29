const std = @import("std");
const Io = std.Io;
const Writer = std.Io.File.Writer;

const garden = @import("garden");

pub fn main(init: std.process.Init) !void {
    const arena: std.mem.Allocator = init.arena.allocator(); // Never deallocated
    //const io = init.io;
    var stdout_buffer: [1024]u8 = undefined;
    var stdout_writer = Writer.init(
        std.Io.File.stdout(),
        init.io,
        &stdout_buffer
    );
    const stdout = &stdout_writer.interface;

    // Accessing command line arguments:
    const args = try init.minimal.args.toSlice(arena);
    if (args.len != 2) {
        std.process.fatal("Please pass one argument (a filename)", .{});
    }
    try stdout.print("{s}\n", .{args[1]});
    try stdout.flush();
}
