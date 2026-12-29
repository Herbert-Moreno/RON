pub const RONParser = @This();

tree : ?[]RON.RONTable,
backing : std.mem.Allocator,
owned_src : ?[]const u8,

pub fn init(allocator : std.mem.Allocator) RONParser {
    return .{
        .tree = null,
        .backing = allocator,
        .owned_src = null,
    }; 
}
pub fn deinit(self : *RONParser) void {
    if (self.tree) |branches| {
        for (branches) |branch| {
            branch.deinit();
        }
        self.backing.free(branches);
    }
    if (self.owned_src) |src| {
        self.backing.free(src);
    }
}

pub fn parseFile(path : []const u8, allocator : std.mem.Allocator) !RONParser {
    const ext: []const u8 = ".ron";
    if (!(std.mem.count(u8, path, ext) > 0)) {
        return RON.Errors.ParserErrors.FileExtensionInvalid;
    }
    var ls : std.ArrayList(RON.RONLexer.RonToken) = .empty;

    var parser : RONParser = .init(allocator);
    errdefer parser.deinit();

    var threaded: std.Io.Threaded = .init_single_threaded;
    const io = threaded.io();

    const src = try std.Io.Dir.readFileAlloc(std.Io.Dir.cwd(), io, path, allocator, .unlimited);
    defer allocator.free(src);
    
    RON.RONLexer.tokenize(allocator, src, &ls);
    defer ls.deinit(allocator);

    try parser.parse(&ls, src);

    return parser;
}
pub fn parseString(src : []const u8, allocator : std.mem.Allocator) !RONParser {
    var ls : std.ArrayList(RON.RONLexer.RonToken) = .empty;

    var parser : RONParser = .init(allocator);
    errdefer parser.deinit();

    RON.RONLexer.tokenize(allocator, src, &ls);
    defer ls.deinit(allocator);

    try parser.parse(&ls, src);

    return parser;
}
fn parse(
        self : *RONParser, 
        ls : *std.ArrayList(RON.RONLexer.RonToken),
        src : []const u8
    ) !void {

    self.owned_src = try self.backing.dupe(u8, src);
    var idx : usize = 0;
    var current_table_done : bool = true;
    var expecting_params = false;
    while (idx < ls.items.len) : (idx += 1) {
        switch (ls.items[idx].kind) {
            .TK_TABLE => {
                try self.createTable(ls, &idx);
                current_table_done = false;
                expecting_params = true;
            },
            .TK_L_PAREN => {
                if (expecting_params) {
                    try self.createParams(ls, &idx);
                    expecting_params = false;
                }
            },
            .TK_ENTER_TABLE => {
                if (!current_table_done) {
                    try self.createMatrix(ls, &idx);
                }
            },
            .TK_EXIT_TABLE => {
                current_table_done = true;
            },
            .TK_EOF => break,
            else => {}
        }
    }
}
fn createTable(
        self : *RONParser,
        ls : *std.ArrayList(RON.RONLexer.RonToken),
        idx : *usize,
    ) !void {
    if (self.tree) |_| {
        self.tree = try self.backing.realloc(
        self.tree.?, 
        self.tree.?.len + 1
        );
    } else {
        self.tree = try self.backing.alloc(
        RON.RONTable, 
        1
        );
    }

    const length = self.tree.?.len - 1;
    const identifier = self.sliceTok(ls.items[idx.*+1]);
    self.tree.?[length] = .{
        .identifier = identifier,
        .manager = .init(self.backing),
        .columns = &.{},
        .matrix = &.{},
    };
}
fn createParams(
        self : *RONParser, 
        ls : *std.ArrayList(RON.RONLexer.RonToken),
        idx : *usize,
    ) !void {
    std.debug.assert(ls.items[idx.*].kind == .TK_L_PAREN);

    var count: usize = 0;
    var i: usize = idx.* + 1;
    while (i < ls.items.len) : (i += 1) {
        switch (ls.items[i].kind) {
            .TK_R_PAREN => break,
            .TK_IDENTIFIER => count += 1,
            .TK_COMMA, .TK_TAB, .TK_BREAK_LINE => {},
            .TK_ENTER_TABLE => return RON.Errors.ParserErrors.ParamsNotFinished,
            else => {},
        }
    }
    if (i >= ls.items.len) return RON.Errors.ParserErrors.UnterminatedParams;

    const table = &self.tree.?[self.tree.?.len - 1];
    const cols = try table.manager.allocator().alloc([]const u8, count);

    var c: usize = 0;
    var j: usize = idx.* + 1;
    while (j < ls.items.len) : (j += 1) {
        switch (ls.items[j].kind) {
            .TK_R_PAREN => break,
            .TK_IDENTIFIER => {
                cols[c] = self.sliceTok(ls.items[j]);
                c += 1;
            },
            else => {},
        }
    }

    table.columns = cols;

    idx.* = j;
}
inline fn sliceTok(self: *const RONParser, tk: RON.RONLexer.RonToken) []const u8 {
    const src = self.owned_src.?;
    const end = if (tk.end > tk.start) tk.end - 1 else tk.start;
    return src[tk.start..end];
}
fn createMatrix(
        self : *RONParser, 
        ls : *std.ArrayList(RON.RONLexer.RonToken),
        idx : *usize,
    ) !void {
    std.debug.assert(ls.items[idx.*].kind == .TK_ENTER_TABLE);
    
    const table = &self.tree.?[self.tree.?.len - 1];

    var rows_count: usize = 0;
    const cols_count : usize = table.columns.len;
    var i: usize = idx.* + 1;
    while (i < ls.items.len) : (i += 1) {
        switch (ls.items[i].kind) {
            .TK_EXIT_TABLE => break,
            .TK_BREAK_LINE => {
                if (i + 1 < ls.items.len and ls.items[i + 1].kind != .TK_EXIT_TABLE) rows_count += 1;
            },
            .TK_COMMA, .TK_TAB => {},
            .TK_EOF => return RON.Errors.ParserErrors.TableNotFinished,
            else => {},
        }
    }
    if (i >= ls.items.len) return RON.Errors.ParserErrors.UnterminatedTableValues;
    if (ls.items[i].kind == .TK_TABLE) return RON.Errors.ParserErrors.UnterminatedTableValues;

    const matrix = try table.manager.allocator().alloc([]RON.RONTable.Field, rows_count);
    for (0..rows_count) |r| {
        matrix[r] = try table.manager.allocator().alloc(RON.RONTable.Field, cols_count);
        for (0..cols_count) |j| {
            matrix[r][j].col = &table.columns[j];
        }
    }

    var r: usize = 0;
    var c: usize = 0;
    i = idx.* + 1;
    while (i < ls.items.len) : (i += 1) {
        switch (ls.items[i].kind) {
            .TK_BREAK_LINE => { if (c > 0) { r += 1; c = 0; } },
            .TK_COMMA, .TK_TAB => {},
            .TK_IDENTIFIER => {
                if (r < rows_count and c < cols_count) {
                    matrix[r][c].value = try self.createValue(self.sliceTok(ls.items[i]));
                    c += 1;
                }
            },
            .TK_EXIT_TABLE => break,
            .TK_EOF => return RON.Errors.ParserErrors.TableNotFinished,
            else => {},
        }
    }

    table.matrix = matrix;
    idx.* = i;
}
fn createValue(self: *const RONParser, text: []const u8) !RON.RONTable.Value {
    _ = self;
    if (text.len == 0) return RON.Errors.ParserErrors.EmptyValue;

    if (std.mem.eql(u8, text, "true"))  return .{ .boolean = true };
    if (std.mem.eql(u8, text, "false")) return .{ .boolean = false };

    if (text.len >= 2 and text[0] == '"' and text[text.len-1] == '"')
        return .{ .string = text[1..text.len-1] };

    if (std.fmt.parseInt(i64, text, 10)) |v| {
        return .{ .int = v };
    } else |_| {}
    if (std.fmt.parseFloat(f64, text)) |v| {
        return .{ .float = v };
    } else |_| {}

    return RON.Errors.ParserErrors.InvalidValue;
}

pub fn addTableFromSlice(self : *RONParser,
    comptime T: type,
    options : struct {
        data : [][]T,
        identifier : []const u8,
        columns : [][]const u8,
    }) !void {
    if (self.tree) |_| {
        self.tree = try self.backing.realloc(
        self.tree.?, 
        self.tree.?.len + 1
        );
    } else {
        self.tree = try self.backing.alloc(
        RON.RONTable, 
        1
        );
    }
    const length = self.tree.?.len - 1;
    const table = &self.tree.?[length];
    table.manager = .init(self.backing);
    errdefer table.deinit();

    const columns = try table.manager.allocator().alloc([]const u8, options.columns.len);
    for (0..columns.len) |i| {
        columns[i] = try table.manager.allocator().dupe(u8, options.columns[i]);
    }
    const matrix = try table.manager.allocator().alloc([]RON.RONTable.Field, options.data.len);
    for (0..options.data.len) |r| {
        matrix[r] = try table.manager.allocator().alloc(RON.RONTable.Field, options.columns.len);
        for (0..options.columns.len) |j| {
            matrix[r][j].col = &columns[j];
            matrix[r][j].value = switch (@typeInfo(T)) {
                .int => .{ .int = @intCast(options.data[r][j]) },
                .float => .{ .float = @floatCast(options.data[r][j]) },
                .@"bool" => .{ .boolean = options.data[r][j] },
                .pointer => .{ .string = try table.manager.allocator().dupe(u8, options.data[r][j]) },
                else => {}
            };
        }
    }
    table.identifier = try table.manager.allocator().dupe(u8, options.identifier);
    table.columns = columns;
    table.matrix = matrix;
}
pub fn getTable(self : *RONParser, id : []const u8) !*const RON.RONTable {
    if (self.tree) |branches| {
        for (branches) |*branch| {
            if (std.mem.eql(u8, id, branch.identifier)) return branch;
        }
    }
    return RON.TableErrors.TableNotFound;
}

const RON = @import("root.zig");
const std = @import("std");