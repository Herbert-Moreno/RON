pub const RONTable = @This();

identifier : []const u8,
columns : [][]const u8,
matrix : [][]Field,

///The return slice of fields needs to be freed;
pub fn getCol(self : *const RONTable, allocator : std.mem.Allocator, col : []const u8) !?[]Field {
    var idx : ?usize = null;

    for (self.columns, 0..) |item, i| {
        if (std.mem.eql(u8, item, col)) {
            idx = i;
            break;
        }
    }
    const id = idx orelse return null;

    const res = try allocator.alloc(Field, self.matrix.len);
    errdefer allocator.free(res);
    
    for (0..self.matrix.len) |i| {
        res[i] = self.matrix[i][id];
    }
    return res;
}
///The return slice of fields needs to be freed;
pub fn getRow(self : *const RONTable, allocator : std.mem.Allocator, row : usize) !?[]Field {
    if (row >= self.matrix.len) {return null;}

    const res = try allocator.alloc(Field, self.columns.len);
    errdefer allocator.free(res);
    
    for (0..self.columns.len) |i| {
        res[i] = self.matrix[row][i];
    }
    return res;
}
pub fn getField(self : *const RONTable, row : usize, col : []const u8) ?Field {
    var idx : ?usize = null;

    for (self.columns, 0..) |item, i| {
        if (std.mem.eql(u8, item, col)) {
            idx = i;
        }
    }
    const id = idx orelse return null;

    if (row < self.matrix.len) {
        return self.matrix[row][id];
    }
    return null;
}

pub fn deinit(self : *const RONTable, alloc : std.mem.Allocator) void {
    for (self.matrix) |row| alloc.free(row);
    alloc.free(self.matrix);
    alloc.free(self.columns);
}

pub const Value = union(enum) {
    int: i64,
    float: f64,
    string: []const u8,
    boolean: bool,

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