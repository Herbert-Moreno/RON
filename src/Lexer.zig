pub const RONLexer = @This();

const yylex = struct {
    current : u8,
    ahead : u8,
    index : usize,

    pub fn next(self : *yylex, _src : []const u8) bool {
        if (self.index < _src.len) {
            self.current = _src[self.index];
            self.index +%= 1;
            if (self.index < _src.len) {
                self.ahead = _src[self.index];
            } else {
                self.ahead = _src[self.index-1];
            }
            return true;
        } else {
            return false;
        }
    }
};

fn isSpecial(ch : u8) bool {
    if (('(' == ch) or (')' == ch)) {return true;}
    if (('\n' == ch) or ('\r' == ch) or ('\t' == ch)) {return true;}
    if (',' == ch) {return true;}
    return false;
}

pub const LexError = error {
    UnfinishedString,
};

pub fn tokenize(allocator : std.mem.Allocator, src : []const u8, ls : *std.ArrayList(RonToken)) void {
    var start : u32 = 0;
    var end : u32 = 0;
    var word : std.ArrayList(u8) = .empty;
    defer word.clearAndFree(allocator);
    var lexer : yylex = .{
        .index = 0,
        .current = src[0],
        .ahead = src[0],
    };

    while (lexer.index <= src.len + 1) {
    	if (!lexer.next(src)) {
            break;
        }
        end = @intCast(lexer.index);

        if (lexer.current == ' ') {
            continue;
        }

        if (getToken(word.items) != .TK_UNKNOWN) {
            std.debug.print("{s}", .{word.items});
            std.debug.print("\n ", .{});
            appendToken(allocator, getToken(word.items), start, end, ls);
            start = end - 1;
            word.clearAndFree(allocator);
        } else if (isSpecial(lexer.current)) {
            std.debug.print("{s}", .{word.items});
            std.debug.print("\n ", .{});
            appendToken(allocator, .TK_IDENTIFIER, start, end, ls);
            start = end - 1;
            word.clearAndFree(allocator);
        }

        word.append(allocator, lexer.current) catch |err| {
            std.debug.print("memory error: {any}", .{err});
            @panic("error");
        };
    }

    if (getToken(word.items) != .TK_UNKNOWN) {
        appendToken(allocator, getToken(word.items), start, end, ls);
        start = end;
    }
    appendToken(allocator, .TK_EOF, @intCast(src.len), @intCast(src.len), ls);
}

fn appendToken(allocator : std.mem.Allocator, tk : TKind, s : u32, e :u32, ls : *std.ArrayList(RonToken)) void {
    ls.append(allocator, .new(tk, s, e)) catch |err| {
        std.debug.print("memory error: {any}", .{err});
        @panic("error");
    };
}

fn getToken(key : []u8) TKind {
    if (std.mem.eql(u8, key, "@Table")) return .TK_TABLE;
    if (std.mem.eql(u8, key, "@then")) return .TK_ENTER_TABLE;
    if (std.mem.eql(u8, key, "@end")) return .TK_EXIT_TABLE;
    if (std.mem.eql(u8, key, "(")) return .TK_L_PAREN;
    if (std.mem.eql(u8, key, ")")) return .TK_R_PAREN;
    if (std.mem.eql(u8, key, ",")) return .TK_COMMA;
    if (std.mem.eql(u8, key, "\r")) return .TK_TAB;
    if (std.mem.eql(u8, key, "\t")) return .TK_TAB;
    //if (std.mem.eql(u8, key, "\\\\")) return .TK_COMMENT;
    if (std.mem.eql(u8, key, "\n")) return .TK_BREAK_LINE;
    return .TK_UNKNOWN;
}

pub const TKind = enum(u8) {
    TK_TABLE = 1,
    TK_ENTER_TABLE = 2,
    TK_EXIT_TABLE = 3,
    TK_IDENTIFIER = 4,
    TK_L_PAREN = 7,
    TK_R_PAREN = 8,
    TK_COMMA = 9,
    TK_TAB = 252,
    TK_BREAK_LINE = 253,
    TK_EOF = 254,
    TK_UNKNOWN = 255,
};

pub const RonToken = struct {
    kind : TKind,
    start : u32,
    end : u32,

    pub fn new(kind : TKind, start : u32, end : u32) RonToken {
        return .{
            .kind = kind,
            .start = start,
            .end = end
        };
    }
};

const std = @import("std");
