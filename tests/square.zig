const RON = @import("RON");
const std = @import("std");

test "Square" {
    var Square = try RON.RONParser.parseFile("tests/square.ron", std.testing.allocator);
    const vert = try Square.getTable("Vertices");
    std.debug.print("{f}\n", .{vert});
    Square.deinit();
}
