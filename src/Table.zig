pub const RONTable = @This();

identifier : []const u8,
columns : [][]const u8,
matrix : [][]Field,
manager : std.heap.ArenaAllocator,

pub fn format(self : RONTable, writer : *std.Io.Writer) std.Io.Writer.Error!void {
    try writer.print("Table : {s} {{\n", .{self.identifier});
    try writer.print("Columns : {{", .{});
    for (self.columns) |col| {
        try writer.print(" {s}", .{col});
        try writer.print(",", .{});
    }
    try writer.print(" }}\n", .{});
    try writer.print("Matrix : {{\n", .{});
    for (0..self.matrix.len) |i| {
        for (0..self.matrix[0].len) |j| {
            try writer.print(" {f}", .{self.matrix[i][j]});
            try writer.print(", ", .{});
        }
        try writer.print("\n", .{});
    }
    try writer.print(" }}\n", .{});
    try writer.print("}}", .{});
}

///Returns the allocated array of Fields from the matrix selected by it's column;
///The return needs to be freed;
pub fn getCol(self : *const RONTable, allocator : std.mem.Allocator, col : []const u8) ![]Field {
    var idx : ?usize = null;

    for (self.columns, 0..) |item, i| {
        if (std.mem.eql(u8, item, col)) {
            idx = i;
            break;
        }
    }
    const id = idx orelse return RON.TableErrors.ColumnNotFound;

    const res = try allocator.alloc(Field, self.matrix.len);
    errdefer allocator.free(res);
    
    for (0..self.matrix.len) |i| {
        res[i] = self.matrix[i][id];
    }
    return res;
}
pub fn getColSlice(self : *const RONTable, comptime T : type, allocator : std.mem.Allocator, col : []const u8) ![]T {
    var idx : ?usize = null;

    for (self.columns, 0..) |item, i| {
        if (std.mem.eql(u8, item, col)) {
            idx = i;
            break;
        }
    }
    const id = idx orelse return RON.TableErrors.ColumnNotFound;

    const res = try allocator.alloc(T, self.matrix.len);
    errdefer allocator.free(res);
    
    for (0..self.matrix.len) |i| {
        const v = self.matrix[i][id].value;
        res[i] = switch (@typeInfo(T)) {
            .int => switch (v) {
                .int => |x| @intCast(x),
                else => return RON.TableErrors.SliceTypeMismatch,
            },
            .float => switch (v) {
                .float => |x| @floatCast(x),
                else => return RON.TableErrors.SliceTypeMismatch,
            },
            .@"bool" => switch (v) {
                .boolean => |x| x,
                else => return RON.TableErrors.SliceTypeMismatch,
            },
            .pointer => switch (v) {
                .string => |x| x,
                else => return RON.TableErrors.SliceTypeMismatch,
            },
            else => @compileError("unsupported T for tableToSlice"),
        };
    }
    return res;
}
///use helper freeTable(allocator, Table); for dealocating the matrix;
pub fn getExceptCol(self : *const RONTable, allocator : std.mem.Allocator, exception : []const u8) ![][]Field {
    var idx : ?usize = null;

    for (self.columns, 0..) |item, i| {
        if (std.mem.eql(u8, item, exception)) {
            idx = i;
        }
    }
    const id = idx orelse return RON.TableErrors.ColumnNotFound;
    var mat = try allocator.alloc([]Field, self.matrix.len);
    var allocated_rows: usize = 0;
    errdefer {
        for (mat[0..allocated_rows]) |row| allocator.free(row);
        allocator.free(mat);
    }

    for (0..self.matrix.len) |i| {
        mat[i] = try allocator.alloc(Field, self.columns.len - 1);
        allocated_rows += 1;
        var c: usize = 0;
        for (0..self.columns.len) |j| {
            if (j == id) continue;
            mat[i][c] = self.matrix[i][j];
            c += 1;
        }
    }
    return mat;
}
pub fn getExceptColSlice(self : *const RONTable, comptime T : type, allocator : std.mem.Allocator, exception : []const u8) ![][]T {
    var idx : ?usize = null;

    for (self.columns, 0..) |item, i| {
        if (std.mem.eql(u8, item, exception)) {
            idx = i;
        }
    }
    const id = idx orelse return RON.TableErrors.ColumnNotFound;
    var mat = try allocator.alloc([]T, self.matrix.len);
    var allocated_rows: usize = 0;
    errdefer {
        for (mat[0..allocated_rows]) |row| allocator.free(row);
        allocator.free(mat);
    }

    for (0..self.matrix.len) |i| {
        mat[i] = try allocator.alloc(T, self.columns.len - 1);
        allocated_rows += 1;
        var c: usize = 0;
        for (0..self.columns.len) |j| {
            if (j == id) continue;
            const v = self.matrix[i][j].value;
            mat[i][c] = switch (@typeInfo(T)) {
                .int => switch (v) {
                    .int => |x| @intCast(x),
                    else => return RON.TableErrors.SliceTypeMismatch,
                },
                .float => switch (v) {
                    .float => |x| @floatCast(x),
                    else => return RON.TableErrors.SliceTypeMismatch,
                },
                .@"bool" => switch (v) {
                    .boolean => |x| x,
                    else => return RON.TableErrors.SliceTypeMismatch,
                },
                .pointer => switch (v) {
                    .string => |x| x,
                    else => return RON.TableErrors.SliceTypeMismatch,
                },
                else => @compileError("unsupported T for tableToSlice"),
            };
            c += 1;
        }
    }
    return mat;
}

///Returns the allocated array of Fields from the matrix selected by it's row;
///The return needs to be freed;
pub fn getRow(self : *const RONTable, allocator : std.mem.Allocator, row : usize) ![]Field {
    if (row >= self.matrix.len) {return RON.TableErrors.RowIndexOutOfRange;}

    const res = try allocator.alloc(Field, self.columns.len);
    errdefer allocator.free(res);
    
    for (0..self.columns.len) |i| {
        res[i] = self.matrix[row][i];
    }
    return res;
}
pub fn getRowSlice(self : *const RONTable, comptime T : type, allocator : std.mem.Allocator, row : usize) ![]T {
    if (row >= self.matrix.len) {return RON.TableErrors.RowIndexOutOfRange;}

    const res = try allocator.alloc(T, self.columns.len);
    errdefer allocator.free(res);
    
    for (0..self.columns.len) |i| {
        const v = self.matrix[row][i].value;
        res[i] = switch (@typeInfo(T)) {
            .int => switch (v) {
                .int => |x| @intCast(x),
                else => return RON.TableErrors.SliceTypeMismatch,
            },
            .float => switch (v) {
                .float => |x| @floatCast(x),
                else => return RON.TableErrors.SliceTypeMismatch,
            },
            .@"bool" => switch (v) {
                .boolean => |x| x,
                else => return RON.TableErrors.SliceTypeMismatch,
            },
            .pointer => switch (v) {
                .string => |x| x,
                else => return RON.TableErrors.SliceTypeMismatch,
            },
            else => @compileError("unsupported T for tableToSlice"),
        };
    }
    return res;
}


///Returns the Field from the matrix selected by it's row and col;
pub fn getField(self : *const RONTable, row : usize, col : []const u8) Field {
    var idx : ?usize = null;

    for (self.columns, 0..) |item, i| {
        if (std.mem.eql(u8, item, col)) {
            idx = i;
        }
    }
    const id = idx orelse return RON.TableErrors.ColumnNotFound;

    if (row < self.matrix.len) {
        return self.matrix[row][id];
    }
    return RON.TableErrors.RowIndexOutOfRange;
}

/// Returns a slice of type T, the T type needs to match all the values in the Table Matrix 
/// Use freeTableToSlice() helper for dealocating;
pub fn tableToSlice(self : *const RONTable, comptime T : type, allocator : std.mem.Allocator) ![][]T {
    var slice = try allocator.alloc([]T, self.matrix.len);
    var allocated_rows : usize = 0;
    errdefer {
        for (slice[0..allocated_rows]) |row| allocator.free(row);
        allocator.free(slice);
    }
    
    for (0..slice.len) |i| {
        slice[i] = try allocator.alloc(T, self.columns.len);
        allocated_rows += 1;
        for (0..self.columns.len) |j| {
            const v = self.matrix[i][j].value;
            slice[i][j] = switch (@typeInfo(T)) {
                .int => switch (v) {
                    .int => |x| @intCast(x),
                    else => return RON.TableErrors.SliceTypeMismatch,
                },
                .float => switch (v) {
                    .float => |x| @floatCast(x),
                    else => return RON.TableErrors.SliceTypeMismatch,
                },
                .@"bool" => switch (v) {
                    .boolean => |x| x,
                    else => return RON.TableErrors.SliceTypeMismatch,
                },
                .pointer => switch (v) {
                    .string => |x| x,
                    else => return RON.TableErrors.SliceTypeMismatch,
                },
                else => @compileError("unsupported T for tableToSlice"),
            };
        }
    }
    return slice;
}
/// Helper function for dealocating slice created by tableToSlice();
pub fn freeTableToSlice(comptime T : type, allocator : std.mem.Allocator, slice : [][]T) void {
    for (slice) |v| allocator.free(v);
    allocator.free(slice);
}
pub fn freeTable(allocator : std.mem.Allocator, table : [][]Field) void {
    for (table) |v| allocator.free(v);
    allocator.free(table);
}
pub fn deinit(self : *const RONTable) void {
    self.manager.deinit();
}

pub const Value = union(enum) {
    int : i64,
    float : f64,
    string : []const u8,
    boolean : bool,

    pub fn format(self : Value, writer : *std.Io.Writer) std.Io.Writer.Error!void {
        switch (self) {
            .int => |x| try writer.print("{d}", .{x}),
            .float => |x| try writer.print("{d}", .{x}),
            .string => |s| try writer.print("\"{s}\"", .{s}),
            .boolean => |b| try writer.print("{s}", .{if (b) "true" else "false"}),
        }
    }
};

pub const Field = struct {
    col : *[]const u8,
    value : Value,

    pub fn getIdentifier(self : *const Field) []const u8 {
        return self.col.*;
    }
    pub fn getValue(self : *const Field) Value {
        return self.value;
    }
    pub fn format(self : Field, writer : *std.Io.Writer) std.Io.Writer.Error!void {
        try writer.print("{{ {s} : {any} }}", .{self.col.*, self.value});
    }
};

const std = @import("std");
const RON = @import("root.zig");
