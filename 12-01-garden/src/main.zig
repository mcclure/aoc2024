const std = @import("std");
const Io = std.Io;
const ArrayList = std.ArrayList;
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

    const cwd = std.Io.Dir.cwd();
    const file = try cwd.openFile(
        init.io, args[1], .{ .mode = .read_only }
    );

    // While writing the file read, I realized a better approach would have been to use readFileAlloc:
    // https://github.com/tr1ckydev/zig_guides/blob/main/guides/filesystem/read_a_file.zig
    // but by the time I found that, I became set on learning to use ArrayList.
    const read_buffer_size = 1024;
    var read_buffer: [read_buffer_size]u8 = undefined;
    var read_buffer2: [read_buffer_size]u8 = undefined; // ???
    var read_object = file.reader(init.io, &read_buffer);
    var reader = &read_object.interface;

    var read_list: ArrayList(u8) = .empty;
    defer read_list.deinit(arena);
    while (true) {
        const n = try reader.readSliceShort(&read_buffer2);
        try read_list.appendSlice(arena, read_buffer2[0..n]);
        if (n < read_buffer_size) break;
    }

    try stdout.print("{s}\n", .{read_list.items});
    try stdout.flush();
}
