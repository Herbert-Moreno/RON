
test "Cube" {
    var Cube = try RON.RONParser.parseFile("tests/cube.ron", std.testing.allocator);
    const vert = Cube.getTable("Vertices");
    const ed = Cube.getTable("Edges");
    if (vert) |b| {
        std.debug.print("{f}\n", .{b});
    }
    if (ed) |b| {
        std.debug.print("{f}", .{b});
    } 
    Cube.deinit();
}

const RON = @import("RON");
const std = @import("std");
