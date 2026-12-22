var testron = \\ 
\\@Table Square(X, Y, Z) @then
\\  true, 1.0, 0.0
\\  1.0, -1.0, 0.0
\\  -1.0, 1.0, 0.0
\\  -1.0, -1.0, 0.0
\\@end
;

pub fn main(init : std.process.Init) !void {
    var tables = try RON.RONParser.parseString(testron, init.gpa);
    const square = tables.getTable("Square");
    const bol = square.?.getField(0, "X");
    if (bol) |b| {
        std.debug.print("{f}", .{b});
    }
    tables.deinit(init.gpa);
}

const RON = @import("RON");
const std = @import("std");
