const RON = @import("RON");
const std = @import("std");

test "Square" {
    var Square = try RON.RONParser.parseFile("tests/square.ron", std.testing.allocator);
    const vert = Square.getTable("Vertices");
    if (vert) |b| {
        std.debug.print("{f}\n", .{b});
    }
    Square.deinit();
}