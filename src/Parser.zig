pub const RONParser = @This();

tree : ?[]RON.RONTable,
owned_src : ?[]const u8,

pub fn init() RONParser {
    return .{
        .tree = null,
        .owned_src = null,
    }; 
}
pub fn deinit(self : *RONParser, alloc : std.mem.Allocator) void {
    if (self.tree) |branches| {
        for (branches) |branch| {
            branch.deinit(alloc);
        }
        alloc.free(branches);
    }
    if (self.owned_src) |owned| {
        alloc.free(owned);
    }
}

pub fn parseString(src : []const u8, alloc : std.mem.Allocator) !RONParser {
    var ls : std.ArrayList(RON.RONLexer.RonToken) = .empty;
    var parser : RONParser = .init();

    RON.RONLexer.tokenize(alloc, src, &ls);
    defer ls.deinit(alloc);

    try parser.parse(&ls, alloc, src);
    errdefer parser.deinit(alloc);

    return parser;
}

pub fn parse(
        self : *RONParser, 
        ls : *std.ArrayList(RON.RONLexer.RonToken), 
        alloc : std.mem.Allocator, 
        src : []const u8
    ) !void {

    self.owned_src = try alloc.dupe(u8, src);
    var idx : usize = 0;
    var current_table_done : bool = true;
    var expecting_params = false;
    while (idx < ls.items.len) : (idx += 1) {
        switch (ls.items[idx].kind) {
            .TK_TABLE => {
                try self.createTable(ls, alloc, &idx);
                current_table_done = false;
                expecting_params = true;
            },
            .TK_L_PAREN => {
                if (expecting_params) {
                    try self.createParams(ls, alloc, &idx);
                    expecting_params = false;
                }
            },
            .TK_ENTER_TABLE => {
                if (!current_table_done) {
                    try self.createMatrix(ls, alloc, &idx);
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
        alloc : std.mem.Allocator,
        idx : *usize,
    ) !void {
    if (self.tree) |_| {
        self.tree = try alloc.realloc(
        self.tree.?, 
        self.tree.?.len + 1
        );
    } else {
        self.tree = try alloc.alloc(
        RON.RONTable, 
        1
        );
    }

    const length = self.tree.?.len - 1;
    const identifier = self.sliceTok(ls.items[idx.*+1]);
    self.tree.?[length] = .{
        .identifier = identifier,
        .columns = &.{},
        .matrix = &.{},
    };
}
fn createParams(
        self : *RONParser, 
        ls : *std.ArrayList(RON.RONLexer.RonToken), 
        alloc : std.mem.Allocator,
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

    const cols = try alloc.alloc([]const u8, count);

    const table = &self.tree.?[self.tree.?.len - 1];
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
        alloc : std.mem.Allocator,
        idx : *usize,
    ) !void {
    std.debug.assert(ls.items[idx.*].kind == .TK_ENTER_TABLE);

    var rows_count: usize = 0;
    const cols_count : usize = self.tree.?[self.tree.?.len - 1].columns.len;
    var i: usize = idx.* + 1;
    while (i < ls.items.len) : (i += 1) {
        switch (ls.items[i].kind) {
            .TK_EXIT_TABLE => break,
            .TK_BREAK_LINE => { if (ls.items[i+1].kind != .TK_EXIT_TABLE) {rows_count += 1;}},
            .TK_COMMA, .TK_TAB => {},
            .TK_EOF => return RON.Errors.ParserErrors.TableNotFinished,
            else => {},
        }
    }
    if (i >= ls.items.len) return RON.Errors.ParserErrors.UnterminatedTableValues;
    if (ls.items[i].kind == .TK_TABLE) return RON.Errors.ParserErrors.UnterminatedTableValues;

    const matrix = try alloc.alloc([]RON.RONTable.Field, rows_count);
    for (0..rows_count) |r| {
        matrix[r] = try alloc.alloc(RON.RONTable.Field, cols_count);
        for (0..cols_count) |j| {
            matrix[r][j].col = &self.tree.?[self.tree.?.len - 1].columns[j];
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

    self.tree.?[self.tree.?.len - 1].matrix = matrix;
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

pub fn getTable(self : *RONParser, id : []const u8) ?RON.RONTable {
    if (self.tree) |branches| {
        for (branches) |branch| {
            if (std.mem.eql(u8, id, branch.identifier)) return branch;
        }
    }
    return null;
}

const RON = @import("root.zig");
const std = @import("std");