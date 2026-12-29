## QuickStart
```bash
zig fetch --save git+https://github.com/Herbert-Moreno/RON.git
```
### Build Setting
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

const sqr = \\@Table Vertices(x, y, z) @then
\\  1.0, 1.0, 0.0
\\  1.0, -1.0, 0.0
\\  -1.0, 1.0, 0.0
\\  -1.0, -1.0, 0.0
\\@end
;

pub fn main(init : std.process.Init) !void {
    var Square = try RON.RONParser.parseString(sqr, std.testing.allocator);
    defer Square.deinit();

    const vert = Square.getTable("Vertices").?;
    std.debug.print("{f}\n", .{vert});
}
```
### Output
```bash
Table : Vertices {
Columns : { x, y, z, }
Matrix : {
 { x : .{ .float = 1 } },  { y : .{ .float = 1 } },  { z : .{ .float = 0 } }, 
 { x : .{ .float = 1 } },  { y : .{ .float = -1 } },  { z : .{ .float = 0 } }, 
 { x : .{ .float = -1 } },  { y : .{ .float = 1 } },  { z : .{ .float = 0 } }, 
 { x : .{ .float = -1 } },  { y : .{ .float = -1 } },  { z : .{ .float = 0 } }, 
 }
}
```