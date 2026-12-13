//! Defines CSV dialect configuration options.

const std = @import("std");
const LineEnding = @import("LineEnding.zig").LineEnding;

/// Configuration options that define how CSV data is formatted.
///
/// A dialect controls the characters and conventions used when parsing
/// or writing CSV data, including fields separators, quoting, and line
/// endings.
pub const Dialect = struct {
    /// Errors that can occur when validating a CSV dialect.
    pub const Error = error{
        /// The current dialect is invalid.
        InvalidDialect,
    };

    /// Field separator character.
    ///
    /// Defaults to a comma (`,`).
    separator: u8 = ',',

    /// Quote character used to delimit fields containing special characters.
    ///
    /// Defaults to a double quote (`"`).
    quote: u8 = '"',

    /// Line ending convention used by the CSV data.
    ///
    /// Defaults to line feed (`.lf`).
    line_ending: LineEnding = .lf,

    /// Returns whether `c: chararacter` is the configured field separator.
    pub fn isSeparator(self: Dialect, c: u8) bool {
        return c == self.separator;
    }

    /// Returns wheter `c: character` is the configured quote character.
    pub fn isQuote(self: Dialect, c: u8) bool {
        return c == self.quote;
    }

    /// Validates the dialect configuration.
    ///
    /// A valid dialect must satisfy:
    /// - Separator and quote characters and line ending must differ.
    /// - Neither separator nor quote can be a line-ending character.
    pub fn validate(self: Dialect) Error!void {
        const line_ending = self.line_ending.bytes();

        if (self.separator == self.quote or
            std.mem.indexOfScalar(u8, line_ending, self.separator) != null or
            std.mem.indexOfScalar(u8, line_ending, self.quote) != null or
            self.separator == '\r' or
            self.separator == '\n' or
            self.quote == '\r' or
            self.quote == '\n')
        {
            return error.InvalidDialect;
        }
    }

    /// Returns whether a line ending starts at `pos` in `input`.
    ///
    /// The check depends on the configured `line_ending` convention.
    /// For multi-character line endings (e.g. `.crlf`) all their bytes
    /// must be present.
    pub fn isLineEnding(self: Dialect, input: []const u8, pos: usize) bool {
        if (pos >= input.len) return false;

        return switch (self.line_ending) {
            .lf => input[pos] == '\n',
            .cr => input[pos] == '\r',
            .crlf => input.len - pos >= 2 and
                input[pos] == '\r' and input[pos + 1] == '\n',
        };
    }

    /// Returns whether `c` is part of the configured line ending.
    ///
    /// For `.crlf`, `\r` is considered the line-ending byte because it
    /// starts the configured `\r\n` sequence.
    pub fn isLineEndingByte(self: Dialect, c: u8) bool {
        return switch (self.line_ending) {
            .lf => c == '\n',
            .cr => c == '\r',
            .crlf => c == '\r',
        };
    }
};

const testing = std.testing;

test "validates default dialect" {
    try (Dialect{}).validate();
}

test "rejects identical separator and quote" {
    const dialect = Dialect{
        .separator = ',',
        .quote = ',',
    };

    try testing.expectError(
        error.InvalidDialect,
        dialect.validate(),
    );
}

test "rejects newline separator" {
    const dialect = Dialect{
        .separator = '\n',
    };

    try testing.expectError(
        error.InvalidDialect,
        dialect.validate(),
    );
}

test "rejects carriage return separator" {
    const dialect = Dialect{
        .separator = '\r',
    };

    try testing.expectError(
        error.InvalidDialect,
        dialect.validate(),
    );
}

test "rejects newline quote" {
    const dialect = Dialect{
        .quote = '\n',
    };

    try testing.expectError(
        error.InvalidDialect,
        dialect.validate(),
    );
}

test "rejects carriage return quote" {
    const dialect = Dialect{
        .quote = '\r',
    };

    try testing.expectError(
        error.InvalidDialect,
        dialect.validate(),
    );
}

test "rejects LF as separator with LF line ending" {
    const dialect = Dialect{
        .separator = '\n',
        .line_ending = .lf,
    };

    try testing.expectError(
        error.InvalidDialect,
        dialect.validate(),
    );
}

test "rejects CR as separator with CRLF line ending" {
    const dialect = Dialect{
        .separator = '\r',
        .line_ending = .crlf,
    };

    try testing.expectError(
        error.InvalidDialect,
        dialect.validate(),
    );
}

test "rejects LF as quote with LF line ending" {
    const dialect = Dialect{
        .quote = '\n',
        .line_ending = .lf,
    };

    try testing.expectError(
        error.InvalidDialect,
        dialect.validate(),
    );
}

test "rejects CR as quote with CRLF line ending" {
    const dialect = Dialect{
        .quote = '\r',
        .line_ending = .crlf,
    };

    try testing.expectError(
        error.InvalidDialect,
        dialect.validate(),
    );
}

test "rejects CRLF separator collisions" {
    const dialect = Dialect{
        .separator = '\r',
        .line_ending = .crlf,
    };

    try testing.expectError(
        error.InvalidDialect,
        dialect.validate(),
    );
}

test "rejects LF quote collisions with CRLF" {
    const dialect = Dialect{
        .quote = '\n',
        .line_ending = .crlf,
    };

    try testing.expectError(
        error.InvalidDialect,
        dialect.validate(),
    );
}

test "accepts valid custom dialects" {
    const dialects = [_]Dialect{
        .{ .separator = ';' },
        .{ .separator = '\t' },
        .{ .separator = '|' },
        .{ .separator = ':' },
    };

    for (dialects) |dialect| {
        try dialect.validate();
    }
}

test "default dialect values" {
    const dialect = Dialect{};

    try testing.expectEqual(@as(u8, ','), dialect.separator);
    try testing.expectEqual(@as(u8, '"'), dialect.quote);
    try testing.expectEqual(LineEnding.lf, dialect.line_ending);
}

test "isLineEnding with lf" {
    const dialect = Dialect{ .line_ending = .lf };

    try testing.expect(dialect.isLineEnding("a\n", 1));
    try testing.expect(!dialect.isLineEnding("a\r", 1));
    try testing.expect(!dialect.isLineEnding("ab", 1));
}

test "isLineEnding with cr" {
    const dialect = Dialect{ .line_ending = .cr };

    try testing.expect(dialect.isLineEnding("a\r", 1));
    try testing.expect(!dialect.isLineEnding("a\n", 1));
    try testing.expect(!dialect.isLineEnding("ab", 1));
}

test "isLineEnding with crlf requires both bytes" {
    const dialect = Dialect{ .line_ending = .crlf };

    try testing.expect(dialect.isLineEnding("a\r\n", 1));
    try testing.expect(!dialect.isLineEnding("a\rb", 1));
    try testing.expect(!dialect.isLineEnding("a\n", 1));
}

test "isLineEnding handles out-of-bounds positions" {
    const dialects = [_]Dialect{
        .{ .line_ending = .lf },
        .{ .line_ending = .cr },
        .{ .line_ending = .crlf },
    };

    for (dialects) |dialect| {
        try testing.expect(!dialect.isLineEnding("", 0));
        try testing.expect(!dialect.isLineEnding("a", 1));
        try testing.expect(!dialect.isLineEnding("a", 2));
        try testing.expect(!dialect.isLineEnding("a", std.math.maxInt(usize)));
    }
}

test "isLineEnding handles incomplete crlf at end of input" {
    const dialect = Dialect{ .line_ending = .crlf };

    try testing.expect(!dialect.isLineEnding("\r", 0));
    try testing.expect(!dialect.isLineEnding("a\r", 1));
}
