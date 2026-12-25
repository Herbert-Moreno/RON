const RON = @import("RON");
const std = @import("std");

const employees = \\@Table Employees(Id, FirstName, LastName, Email) @then
\\    1, "Jeanette", "Penddreth", "jpenddreth0@census.gov"
\\    2, "Giavani", "Frediani", "gfrediani1@senate"
\\    3, "Noell", "Bea", "nbea2@imageshack.us"
\\    4, "Willard", "Valek", "wvalek3@vk.com"
\\@end
;

test "Employees" {
    var ron = try RON.RONParser.parseString(employees, std.testing.allocator);
    defer ron.deinit();

    const employees_t = ron.getTable("Employees") orelse RON.TableErrors.TableNotFound;
    std.debug.print("{f}\n", .{employees_t});
}