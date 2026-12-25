const RON = @import("RON");
const std = @import("std");

test "FromSlice" {
    var p = RON.RONParser.init(std.testing.allocator);
    defer p.deinit();

    const data = [_][]i64{
        @constCast(&[_]i64{ 1, 2, 3 }),
        @constCast(&[_]i64{ 4, 5, 6 }),
    };
    const cols = [_][]const u8{ "a", "b", "c" };

    try p.addTableFromSlice(i64, .{
        .data = @constCast(&data),
        .identifier = "Nums",
        .columns = @constCast(&cols),
    });

    const t = p.getTable("Nums") orelse return RON.TableErrors.TableNotFound;
    std.debug.print("{f}\n", .{t});

    const back = try t.tableToSlice(i64, std.testing.allocator);
    defer {
        for (back) |row| std.testing.allocator.free(row);
        std.testing.allocator.free(back);
    }

    try std.testing.expectEqual(@as(usize, 2), back.len);
    try std.testing.expectEqual(@as(usize, 3), back[0].len);
    try std.testing.expectEqual(@as(i64, 1), back[0][0]);
    try std.testing.expectEqual(@as(i64, 6), back[1][2]);
}