+++
title = "Chapter 30: C Interop and Native Libraries"
description = "Call C libraries directly with extern headers, #link, #cname, #c_struct, opaque types, C callbacks, and #export."
weight = 30

[extra]
part = 6
part_label = "Part VI · Projects, Stdlib, Tooling & C Interop"
short_label = "30. C Interop and Native Libraries"
+++
{% raw %}
# Chapter 30: C Interop and Native Libraries

Because Tinoc compiles to standard C11 (or C23) with a clean, predictable ABI, talking to existing C libraries requires zero wrapper generators and zero runtime overhead. Whether you want `libm`, `sqlite3`, `SDL2`, or a custom C file written by a teammate, Tinoc lets you declare the C signatures and call them directly.

In this chapter, we will learn Tinoc's five C-interop tags (`#link`, `#cname`, `#c_struct`, `#align`, `#export`), header-backed `extern` blocks, opaque C pointers, and passing Tinoc procedures as C callbacks.

## Tinoc's Five C-Interop Tags

Every C boundary detail is expressed with one of five explicit tags:

| Tag | What it does |
|---|---|
| `#link "lib"` | Links a native library (for example `#link "m"` passes `-lm` to the linker) |
| `#cname "sym"` | Maps a Tinoc declaration to a different C symbol name (useful when avoiding Tinoc keywords or name collisions) |
| `#c_struct` | Guarantees exact C ABI struct layout with no Tinoc-only reordering |
| `#align N` | Forces explicit byte alignment (`N` must be a power of 2; introduced in [Chapter 14](/chapters/14-structs-and-data-layout/)) |
| `#export "name"` | Exports a `pub proc` with an unmangled C symbol name so C code can call into Tinoc |

## Header-Backed `extern` Blocks

To call C functions from a standard or installed header, wrap their declarations in `extern <header.h> { ... }` (or `extern "local.h" { ... }` for a project header).

Tinoc maps C primitive types cleanly:

- `c_int`, `c_uint`, `c_long`, `c_ulong`, `c_char` match the target platform's C ABI types.
- `c_str` represents a null-terminated C string (`const char *`), whereas Tinoc's `str` is a length-prefixed UTF-8 slice (`{ ptr, len }`).
- `*T` / `*mut T` map to `const T *` / `T *` (from [Chapter 16](/chapters/16-references-and-raw-pointers/)).

<aside class="callout callout-note">
<div class="callout-title">Note</div>
<div class="callout-body">

Already know C or Rust? When you compile with `--c23`, header-backed `extern <header.h>` blocks even emit C23 `static_assert` and `_Generic` signature checks against the real C header so a mismatched return or parameter type fails at compile time instead of causing silent stack corruption!

</div>
</aside>

Let us call `<math.h>` and `<string.h>` directly in `code/ch30/01_c_headers_and_link.tnc`, renaming C's `sqrt` to `c_sqrt` via `#cname`:

```tinoc
import std.io;

#link "m"
extern <math.h> {
    proc hypot(x: f64, y: f64): f64;
    #cname "sqrt"
    proc c_sqrt(x: f64): f64;
}

extern <string.h> {
    proc strlen(s: c_str): usize;
}

proc main(): i32 {
    let dist: f64 = hypot(3.0, 4.0);
    let root: f64 = c_sqrt(81.0);
    let name: c_str = "Prathmesh";
    let nlen: usize = strlen(name);

    io.printlnf("hypot(3, 4)     = {}", dist);
    io.printlnf("c_sqrt(81)      = {}", root);
    io.printlnf("strlen({}) = {}", "Prathmesh", nlen);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch30/01_c_headers_and_link.tnc
  ╭─[ debug · builtin ]
  ├─ front   12.53 ms  lex · parse · sema · codegen
  ├─ cc       2.30 ms  <jit>
  ╰─ ok      14.83 ms
hypot(3, 4)     = 5
c_sqrt(81)      = 9
strlen(Prathmesh) = 9
```

You can also group several C headers under a namespace with `extern import c { <errno.h>; <stdlib.h>; }`, or declare headerless external symbols with `extern proc custom_fn(x: c_int): c_int;`.

## Passing Tinoc Callbacks to C and Exporting to C

Many C APIs (such as `qsort`, GUI event loops, and SQLite row handlers) take a C function pointer as a callback. In Tinoc, a procedure type alias like `type CompareFn = proc(a: *void, b: *void): c_int;` (from [Chapter 10](/chapters/10-methods-and-fn-pointers/)) is directly ABI-compatible with a C function pointer!

Meanwhile, if a C program or shared library needs to call *your* Tinoc procedure, mark it `pub` and attach `#export "c_symbol_name"`.

Let us combine `#c_struct`, C's `qsort` callback, `string.from_cstr`, and `#export` in `code/ch30/02_c_callbacks_and_export.tnc`:

```tinoc
import std {
    io;
    string;
}

#c_struct
struct PlayerScore {
    name: c_str;
    score: i32;
}

type CompareFn = proc(a: *void, b: *void): c_int;

extern <stdlib.h> {
    proc qsort(base: *mut void, nmemb: usize, size: usize, cmp: CompareFn): void;
}

// Exported with a C-compatible symbol name so C code can link and call it
#export "tinoc_bonus_points"
pub proc bonus_points(base: i32): i32 {
    return base + 5;
}

proc cmp_desc(a: *void, b: *void): c_int {
    let pa: *PlayerScore = @cast(*PlayerScore, a);
    let pb: *PlayerScore = @cast(*PlayerScore, b);
    if pb.*.score > pa.*.score { return 1; }
    if pb.*.score < pa.*.score { return -1; }
    return 0;
}

proc main(): i32 {
    mut board: [3]PlayerScore = [
        PlayerScore { .name = "Avi",       .score = bonus_points(84) },
        PlayerScore { .name = "Prathmesh", .score = bonus_points(93) },
        PlayerScore { .name = "Yash",      .score = bonus_points(88) },
    ];

    qsort(@cast(*mut void, &mut board[0]), 3, @size_of(PlayerScore), cmp_desc);

    io.println("Leaderboard (sorted via C qsort):");
    for 0..3 -> i {
        let player_name: str = string.from_cstr(@cast([*]u8, board[i].name));
        io.printlnf("  #{} {} — {} pts", i + 1, player_name, board[i].score);
    }
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch30/02_c_callbacks_and_export.tnc
  ╭─[ debug · builtin ]
  ├─ front   10.22 ms  lex · parse · sema · codegen
  ├─ cc       2.28 ms  <jit>
  ╰─ ok      12.50 ms
Leaderboard (sorted via C qsort):
  #1 Prathmesh — 98 pts
  #2 Yash — 93 pts
  #3 Avi — 89 pts
```

Look closely at how `c_str` converts back to Tinoc `str`: `string.from_cstr(@cast([*]u8, board[i].name))` wraps the null-terminated C pointer into a zero-copy Tinoc `str` slice so `io.printlnf` prints it safely.

## Opaque C Types and the Classic Value Mistake

Many C libraries hide internal struct fields behind an **opaque type** — you only ever hold a pointer to it (`*mut FILE`, `*mut sqlite3`). Declare an opaque struct with a semicolon and no body:

```tinoc
extern <stdio.h> {
    struct FILE;
    proc fopen(path: c_str, mode: c_str): *mut FILE;
    proc fclose(stream: *mut FILE): c_int;
}
```

Because the compiler does not know the size or fields of an opaque C struct, you can pass `*FILE` and `*mut FILE`, but you can **never** allocate or construct a `FILE` by value. Look at `code/ch30/fail_01_opaque_by_value.tnc`:

```tinoc
extern <stdio.h> {
    struct FILE;
    proc fopen(path: c_str, mode: c_str): *mut FILE;
}

proc main(): i32 {
    // Error: FILE is an opaque C struct; only pointers (*FILE / *mut FILE) are allowed
    let f: FILE = .{};
    return 0;
}
```

Exact compiler diagnostic:

```text
error[TYPE]: opaque struct 'FILE' cannot be used in a struct literal
  ╭─[ code/ch30/fail_01_opaque_by_value.tnc:8:19 ]
  │
7 │     // Error: FILE is an opaque C struct; only pointers (*FILE / *mut FILE) are allowed
8 │     let f: FILE = .{};
  │                   ^^^ incomplete opaque C type
9 │     return 0;
  │
  ╰─ help:     opaque structs can only be used behind pointers ('*T' or '*mut T')
```

<aside class="callout callout-pro-tip">
<div class="callout-title">Pro Tip</div>
<div class="callout-body">

Whenever you wrap a C library in Tinoc, put all raw `extern` declarations inside a private or dedicated `ffi.tnc` module and expose a safe Tinoc API (using `str`, slices, `Option`, error unions, and `defer`) on top. We will use this exact architecture when building full projects in Part VII (starting with [Chapter 31](/chapters/31-project-cli-task-manager/)).

</div>
</aside>

<aside class="callout callout-try-it">
<div class="callout-title">Try It Yourself</div>
<div class="callout-body">

### Exercises

### Warm-Up
1. In `01_c_headers_and_link.tnc`, declare `ceil(x: f64): f64` and `floor(x: f64): f64` inside `extern <math.h>` and print `ceil(3.2)` and `floor(3.8)` with `io.printlnf`.
2. Add `strcmp(a: c_str, b: c_str): c_int` to `extern <string.h>` in `01_c_headers_and_link.tnc` and compare `"Avi"` against `"Yash"`.
3. In `02_c_callbacks_and_export.tnc`, change `cmp_desc` into `cmp_asc` so the leaderboard sorts from lowest score to highest.
4. Run `tinoc emit code/ch30/02_c_callbacks_and_export.tnc` and search the emitted C file for `tinoc_bonus_points` to see how `#export` emits the C symbol name.

### Practice
5. Declare `extern <stdlib.h> { proc abs(n: c_int): c_int; }` with `#cname "abs"` named `c_abs` in Tinoc, and test it on `-42` and `17`.
6. Use `extern <stdio.h>` with opaque `struct FILE`, `fopen`, `fputs`, and `fclose` (with `defer`!) to write `"Hello from C stdio!\n"` to `/tmp/tinoc_c_stdio.txt`, checking for `nullptr` before writing.
7. Add a `#c_struct` `Vec3C { x: f32; y: f32; z: f32; }` and verify `@size_of(Vec3C) == 12` using `@assert_eq`.
8. Sort an array of 6 `i32` values using C's `qsort` and print the sorted array with `io.printlnf`.

### Build It
9. Create a tiny `mod_cmath.tnc` wrapper module that hides `extern <math.h>` and exports safe Tinoc procedures `pub proc hypotenuse(a: f64, b: f64): f64` and `pub proc safe_sqrt(x: f64): Option(f64)` (returning `Option(f64).none()` when `x < 0.0`).
10. Write a C `snprintf` wrapper in Tinoc that formats a floating-point value into a stack `[64]u8` buffer and returns a `str` slice via `string.from_cstr`.
11. Extend `PlayerScore` in `02_c_callbacks_and_export.tnc` so ties in `score` are broken alphabetically by `name` using C's `strcmp`.

### Challenge
12. Create a small local C file `helper.c` + `helper.h` defining `int c_checksum(const unsigned char *buf, size_t len);`, compile and link it into a Tinoc project using `tinoc.tncc` (`build.c_flags` / `extern "helper.h"`), and verify it from Tinoc.
13. Write a safe `CFile` wrapper struct in Tinoc around `*mut FILE` with Associated Procedure `CFile.open_write(path: c_str): Option(CFile)` and Receiver Procedures `.write_cstr(s: c_str): bool` and `.close(): void` that sets the inner pointer to `nullptr` to prevent double-close bugs.

</div>
</aside>
{% endraw %}
