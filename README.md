
```bash
zig fetch --save git+https://github.com/Herbert-Moreno/RON.git
```

```zig
const ron_dep = b.dependency("RON", .{
    .target = target,
    .optimize = optimize,
});
exe.root_module.addImport("RON", ron_dep.module("RON"));
```

## Usage

```zig
const RON = @import("RON");
const std = @import("std");

const employees = \\@Table Employees(Id, FirstName, LastName, Email) @then
\\    1, "Jeanette", "Penddreth", "jpenddreth0@census.gov"
\\    2, "Giavani", "Frediani", "gfrediani1@senate"
\\    3, "Noell", "Bea", "nbea2@imageshack.us"
\\    4, "Willard", "Valek", "wvalek3@vk.com"
\\@end
;


pub fn main(init : std.process.Init) !void {
    var ron = try RON.RONParser.parseString(employees, init.gpa);
    defer ron.deinit();

    const employees_t = ron.getTable("Employees") orelse unreachable;
    std.debug.print("{f}\n", .{employees_t});
}
```
### Output
```bash
Table : Employees {
Columns : { Id, FirstName, LastName, Email, }
Matrix : {
    { Id : .{ .int = 1 } },  { FirstName : .{ .string = { 74, 101, 97, 110, 101, 116, 116, 101 } } },  { LastName : .{ .string = { 80, 101, 110, 100, 100, 114, 101, 116, 104 } } },  { Email : .{ .string = { 106, 112, 101, 110, 100, 100, 114, 101, 116, 104, 48, 64, 99, 101, 110, 115, 117, 115, 46, 103, 111, 118 } } }, 
    { Id : .{ .int = 2 } },  { FirstName : .{ .string = { 71, 105, 97, 118, 97, 110, 105 } } },  { LastName : .{ .string = { 70, 114, 101, 100, 105, 97, 110, 105 } } },  { Email : .{ .string = { 103, 102, 114, 101, 100, 105, 97, 110, 105, 49, 64, 115, 101, 110, 97, 116, 101 } } }, 
    { Id : .{ .int = 3 } },  { FirstName : .{ .string = { 78, 111, 101, 108, 108 } } },  { LastName : .{ .string = { 66, 101, 97 } } },  { Email : .{ .string = { 110, 98, 101, 97, 50, 64, 105, 109, 97, 103, 101, 115, 104, 97, 99, 107, 46, 117, 115 } } }, 
    { Id : .{ .int = 4 } },  { FirstName : .{ .string = { 87, 105, 108, 108, 97, 114, 100 } } },  { LastName : .{ .string = { 86, 97, 108, 101, 107 } } },  { Email : .{ .string = { 119, 118, 97, 108, 101, 107, 51, 64, 118, 107, 46, 99, 111, 109 } } }, 
    }
}
```