//! By convention, root.zig is the root source file when making a package.
const std = @import("std");
const Io = std.Io;
const NDArray = @import("ndarray").NDArray;
const Array = NDArray(u8, 2);
const Vector = @Vector(2, isize);
const VectorU = @Vector(2, usize);

const Frame = struct {
	at: Vector,
	dir:u3,
	walls:u3, // count 0-4 of adjacent walls

	fn init(at: Vector) Frame {
        return Frame {
            .at = at,
            .dir = 0,
            .walls = 0
        };
    }
};

fn within(at:Vector,w:isize,h:isize) bool {
	const x, const y = at;
	return x >= 0 and y >= 0 and x < w and y < h;
}

pub fn operate(allocator:std.mem.Allocator, stdout:*std.Io.Writer, _input:Array) !void {
	var input = _input; // FIXME: if const were removed from at() this would not be needed
    const wu, const hu = input.shape;
    const w:isize = @intCast(wu);
    const h:isize = @intCast(hu);
    var status = try Array.init(.{wu, hu}, allocator); // 0 = unvisited 1 = queued 2 = done
    const dirs: [4]Vector = [_]Vector{ Vector{1,0}, Vector{0,1}, Vector{-1, 0}, Vector{0,-1} };
    var score:usize = 0;

    for (0..hu) |yu| {
	    for (0..wu) |xu| {
	    	const y:isize = @intCast(yu);
	    	const x:isize = @intCast(xu);
	    	if (status.at(.{xu,yu}) == 0) {
    			status.setAt(.{xu,yu}, 1);

	    		const at = Vector{x,y};
	    		const root = input.at(.{xu,yu});

				// try stdout.print("\tToplevel check at: {d} char: {c} ({d})\n", .{at, root, root});

	    		var area:usize = 0;
	    		var perimeter:usize = 0;
    	    	var stack: std.ArrayList(Frame) = .empty;
    			defer stack.deinit(allocator);
    			try stack.append(allocator, .init(at));

    			while (stack.items.len > 0) {
    				const frame = &stack.items[stack.items.len-1];
    				if (frame.dir > 3) {
    					area += 1;
    					perimeter += frame.walls;
    					_ = stack.pop();
    				} else {
    					const dir = frame.dir;  frame.dir += 1;
    					const at2 = frame.at + dirs[dir];
    					var at2u:VectorU = undefined;

    					var walkable = within(at2, w, h);
    					if (walkable) {
    						at2u = @intCast(at2);
    						walkable = walkable and input.at(at2u) == root;
							// try stdout.print("\tSecond-level check at: {d} char: {c} ({d}) walkable: {}\n", .{at2, input.at(at2u), input.at(at2u), walkable});
    					}
    					if (!walkable) {
    						frame.walls += 1;
    					} else {
    						if (status.at(at2u) == 0) {
    							status.setAt(at2u, 1);
    							try stack.append(allocator, .init(at2));
    						}
    					}
    				}
    			}

    			try stdout.print("At {d}: Char {c}: area {d}, perimeter {d}\n", .{at, root, area, perimeter});
    			score += area*perimeter;
	    	}
	    }
	}
	try stdout.print("Score: {d}\n", .{score});
	try stdout.flush();
}
