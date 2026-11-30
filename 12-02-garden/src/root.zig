//! Find puzzle solution after puzzle input already complete
const std = @import("std");
const Io = std.Io;
const NDArray = @import("ndarray").NDArray;
const Array = NDArray(u8, 2);
const Array4 = NDArray([4]u8, 2);
const Vector = @Vector(2, isize);
const VectorU = @Vector(2, usize);

const Frame = struct {
	at: Vector, // Space searching
	dir:u3,		// Direction search is facing currently (iterates 0..=3)

	fn init(at: Vector) Frame {
		return Frame {
			.at = at,
			.dir = 0,
		};
	}
};

// Check if vector is "within" NDArray bounds
fn within(at:Vector,w:isize,h:isize) bool {
	const x, const y = at;
	return x >= 0 and y >= 0 and x < w and y < h;
}

// Separate a grid of ASCII art into contiguous fields of same-character area.
// For the resulting polygons, count (1) the number of "sides" (2) the area.
// Sum the sides*area count and print results.
pub fn operate(allocator:std.mem.Allocator, stdout:*std.Io.Writer, _input:Array) !void {
	var input = _input; // FIXME: if const were removed from NDArray at() this would not be needed
	const wu, const hu = input.shape; // For all variables I need an unsigned and signed version.
	const w:isize = @intCast(wu);
	const h:isize = @intCast(hu);
	var status = try Array.init(.{wu, hu}, allocator);
	defer status.deinit();
	const dirs: [4]Vector = [_]Vector{ Vector{1,0}, Vector{0,1}, Vector{-1, 0}, Vector{0,-1} }; // E N W S
	var score:usize = 0;

	// Iterate over input board
	for (0..hu) |yu| {
		for (0..wu) |xu| {
			const y:isize = @intCast(yu);
			const x:isize = @intCast(xu);
			if (status.at(.{xu,yu}) == 0) {
				// Found a "contiguous field" we have not yet operated on.
				status.setAt(.{xu,yu}, 1);

				const at = Vector{x,y};
				const root = input.at(.{xu,yu}); // What ASCII character defines the field?

				// try stdout.print("\tToplevel check at: {d} char: {c} ({d})\n", .{at, root, root});

				// We will do a DFS floodfill search until we've visited every cell in the field.
				var area:usize = 0;
				var sides:usize = 0;
				var stack: std.ArrayList(Frame) = .empty;
				defer stack.deinit(allocator);
				try stack.append(allocator, .init(at));

				// Instead of counting perimeter on the stack, we will make a copy of the board indicating which borders exist
				// for each direction for just this "field".
				var walls = try Array4.init(.{wu, hu}, allocator);
				defer walls.deinit();

				while (stack.items.len > 0) {
					const frame = &stack.items[stack.items.len-1];
					if (frame.dir > 3) {
						// Have looked all 4 direcitons, finished with this cell
						area += 1;
						_ = stack.pop();
					} else {
						// Check each direction one by one, if it's part of the region push it to stack,
						// if it's not part of the region add that edge to the walls map
						const dir = frame.dir;  frame.dir += 1;
						const at2 = frame.at + dirs[dir];
						var at2u:VectorU = undefined;

						var walkable = within(at2, w, h); // Check if part of the region (detect OOB)
						if (walkable) {
							// Check if part of the region (detect different region)
							at2u = @intCast(at2);
							walkable = walkable and input.at(at2u) == root;
							// try stdout.print("\tSecond-level check at: {d} char: {c} ({d}) walkable: {}\n", .{at2, input.at(at2u), input.at(at2u), walkable});
						}
						if (!walkable) {
							// Notice the wall is set wrt at, not at2
							const atu:VectorU = @intCast(frame.at);
							// try stdout.print("\t\tSave wall {d} dir: {d}\n", .{atu, dir});
							var wall = walls.at(atu);
							wall[dir] = 1;
							walls.setAt(atu, wall);
						} else {
							if (status.at(at2u) == 0) {
								status.setAt(at2u, 1); // Don't visit here again
								try stack.append(allocator, .init(at2));
							}
						}
					}
				}

				// Scan walls looking for sides
				for (0..hu) |syu| {
					for (0..wu) |sxu| {
						for (0..4) |dir| {
							// Scan down or across to uncover entire "side"
							var ats:Vector = @intCast(VectorU{sxu, syu});
							const step = dirs[(dir+1)%2]; // Right angle turn, positive dirs only
							var first = true;
							while (true) {
								if (!within(ats, w, h)) { break; } // Went oob
								const atsu:VectorU = @intCast(ats);
								var wall = walls.at(atsu); // What's here?
								// try stdout.print("\t\tSide {d} dir: {d} New? {}\t\twalls {d}{d}{d}{d}\n", .{atsu, dir, first, wall[0],wall[1],wall[2],wall[3]}); // \twalls {d}{d}{d}{d}, wall[0],wall[1],wall[2],wall[3]}
								if (wall[dir] > 0) {
									// try stdout.print("\tSide check at: {d} dir: {d} New? {}\n", .{atsu, dir, first});

									if (first) {
										// Found a previously unrecorded side
										sides += 1;
										first = false;
									}
									wall[dir] = 0; // Erase wall record so we don't count it again
									// try stdout.print("\t\t…\t\t\t\t\twalls {d}{d}{d}{d}\n", .{wall[0],wall[1],wall[2],wall[3]}); // \twalls {d}{d}{d}{d}, wall[0],wall[1],wall[2],wall[3]}
									walls.setAt(atsu, wall);

									ats += step; // If this side continues ,it's in this direction
								} else {
									break; // Stepped out of region
								}
							}
						}
					}
				}

				try stdout.print("At {d}: Char {c}: area {d}, sides {d}\n", .{at, root, area, sides});
				score += area*sides;
			}
		}
	}
	try stdout.print("Score: {d}\n", .{score});
	try stdout.flush();
}
