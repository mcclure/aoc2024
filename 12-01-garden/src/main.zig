const std = @import("std");
const Io = std.Io;
const ArrayList = std.ArrayList;
const Writer = std.Io.File.Writer;
const NDArray = @import("ndarray").NDArray;
const isWhitespace = std.ascii.isWhitespace;
const operate = @import("garden").operate;

const garden = @import("garden");

pub fn main(init: std.process.Init) !void {
    const arena: std.mem.Allocator = init.arena.allocator(); // Never deallocated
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
    var read_buffer: [read_buffer_size]u8 = undefined; // ???
    var read_object = file.reader(init.io, &.{});
    var reader = &read_object.interface;

    var read_list: ArrayList(u8) = .empty;
    defer read_list.deinit(arena);
    while (true) {
        const n = try reader.readSliceShort(&read_buffer);
        try read_list.appendSlice(arena, read_buffer[0..n]);
        if (n < read_buffer_size) break;
    }

//    try stdout.print("{s}\n", .{read_list.items});
//    try stdout.flush();
    var data_len = read_list.items.len;
    while (true) {
        const check = data_len-1;
        if (!isWhitespace(read_list.items[check])) {
            break;
        }
        if (check == 0) {
            std.process.fatal("File contains no non-whitespace chars", .{});
        }
        data_len = check;
    }
    var line_len:usize = 0;
    while (true) {
        if (isWhitespace(read_list.items[line_len])) {
            break;
        }
        line_len += 1;
    }
    if (line_len == 0) {
        std.process.fatal("File begins with whitespace?", .{});
    }
    var line_count = (data_len+1)/(line_len+1);
    // try stdout.print("line_len {d} line_count {d}\n", .{line_len, line_count});
    // try stdout.flush();
    if (line_count*(line_len+1) != data_len + 1) {
        line_count = (data_len+2)/(line_len+2);
        if (line_count*line_len != data_len + 2) {
            std.process.fatal("File does not seem to contain a rectangular grid? Line length {d}, data length {d}.", .{line_len, data_len});
        }
    }

    var input_array = try NDArray(u8, 2).init(.{ line_len, line_count }, arena);
    var x:usize = 0;
    var y:usize = 0;
    var was_whitespace = false;
    for (read_list.items) |item| {
        if (isWhitespace(item)) {
            was_whitespace = true;
        } else {
            if (was_whitespace) {
                was_whitespace = false;
                y += 1;
                x = 0;
            }
            input_array.setAt(.{x, y}, item);
            //try stdout.print("WROTE: {d},{d}: {c}\n", .{x, y, input_array.at(.{x, y})});
            x += 1;
        }
    }

    try operate(arena, stdout, input_array);
}
