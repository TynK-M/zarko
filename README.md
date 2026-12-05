[![Zig](https://img.shields.io/badge/Zig-0.17.1-color?logo=zig&color=%23f3ab20)](https://ziglang.org/) [![CI](https://github.com/TynK-M/zarko/actions/workflows/ci.yml/badge.svg)](https://github.com/TynK-M/zarko/actions/workflows/ci.yml)

# Zarko

A CSV library for Zig.

Zarko provides a simple way to parse and write CSVs while supporting configurable dialects, records, quoting, and line endings.

______________________________________________________________________

## Features

- Parse CSV data from memory
- Write CSV files
- Support quoted fields
- Handle escaped quotes
- Borrow field data directly from the input when possible
- Configure CSV dialect options
  - Field separators
  - Quote characters
  - Line endings

______________________________________________________________________

## Installation

Add Zarko as a dependency in your `build.zig.zon` using the following command:

```bash
zig fetch --save https://github.com/TynK-M/zarko/archive/HEAD.tar.gz
```

Then add it as a dependency in your `build.zig.zon`:

```zig
const zarko_dep = b.dependency("zarko", .{
    .target = target,
    .optimize = optimize,
});
exe.root_module.addImport("zarko", zarko_dep.module("zarko"));
```

And, finally, import it in your Zig code:

```zig
const zarko = @import("zarko");
```

______________________________________________________________________

## Usage

Import Zarko and create a parser with your CSV input.

```zig
const csv =
    \\name,age,city
    \\Matteo,22,Rome
    \\Linus,56,Helsinki
    \\Ada,"36",London
    \\QuoteTest,"312","Hello, ""World!"""
;

var arena = std.heap.ArenaAllocator.init(
    std.heap.page_allocator,
);
defer arena.deinit();

var parser = zarko.Parser.init(arena.allocator(), csv, .{});

while (try parser.next()) |record| {
    for (record.fields) |field| {
        std.debug.print("{s} ", .{field});
    }
    std.debug.print("\n", .{});
}
```

Quoted fields are unwrapped and escaped quotes are unescaped:

```text
"Hello, ""World!"""
```

becomes:

```text
Hello, "World!"
```

______________________________________________________________________

## Examples

Zarko offers pre-created examples under the `examples` folder, to run them use:

```bash
zig build run-<example-name>
```

The existing example names are:

|Name|Corresponding file|
|-|-|
|parser|`examples/parser.zig`|
|file-parser|`examples/file_parser.zig`|
|file-writer|`examples/file_writer.zig`|

______________________________________________________________________

## Records and Memory Management

Zarko does not own the input CSV data. The input slice must remain valid as long as any parser record contains fields borrowed from it.

Each parsed `Record` owns its field slice and any field data that had to be allocated while parsing, such as fields containing escaped quotes.

Records must be deinitialized when they are no longer needed:

```zig
var record = (try parser.next()).?;
defer record.deinit(allocator);
```

Fields that do not require allocation borrow directly from the input. Fields that require quote unescaping are allocated using the allocator provided to the parser and are owned by the corresponding `Record`.

```zig
var first = (try parser.next()).?;
defer first.deinit(allocator);

var second = (try parser.next()).?;
defer second.deinit(allocator);
```

The parser does not own previously returned records.

______________________________________________________________________

## Dialects

CSV formats are not always identical. Zarko allows customizing parsing rules through `Dialect`.

```zig
const dialect = zarko.Dialect{
    .separator = ';',
    .quote = '"',
    .line_ending = .lf,
};
```

For example, this can be used to parse semicolon-separated data:

```text
name;age;city
Matteo;22;Rome
```

______________________________________________________________________

## Contributing

Every contribution is welcome, for more informations regarding contributions refer to [contributing](CONTRIBUTING.md).

______________________________________________________________________

## AI Usage

The code and documentation authored by the project maintainer are 100% human-written, with no AI involvement.

Any bugs, questionable design decisions, or unexpected behavior are entirely a human skill issue. [Mine](https://github.com/TynK-M) , specifically.

______________________________________________________________________

## License

See the [MIT License](LICENSE) for details.
