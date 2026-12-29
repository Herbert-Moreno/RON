
test "Cube" {
    var Cube = try RON.RONParser.parseFile("tests/cube.ron", std.testing.allocator);
    const vert = try Cube.getTable("Vertices");
    const ed = try Cube.getTable("Edges");
    std.debug.print("{f}\n", .{vert});
    std.debug.print("{f}", .{ed});
    Cube.deinit();
}

const RON = @import("RON");
const std = @import("std");
