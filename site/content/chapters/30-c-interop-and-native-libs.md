+++
title = "30. C Interop and Native Libraries"
description = "Call C libraries directly with extern headers, extern import namespaces, local headers, variadics, #link, #cname, #c_struct, #align, #export, and C callbacks."
weight = 30

[extra]
part = 6
part_label = "Part VI · Projects, Stdlib, Tooling & C Interop"
short_label = "30. C Interop and Native Libraries"
+++
{% raw %}
# Chapter 30: C Interop and Native Libraries

Because Tinoc compiles to standard C11 (or C23) with a clean, predictable ABI, talking to existing C libraries requires zero wrapper generators and zero runtime overhead. Whether you want `libm`, `sqlite3`, `SDL2`, or a custom `.h`/`.c` helper written by a teammate, Tinoc lets you declare the C signatures and call them directly.

In this chapter, we cover Tinoc's five C-interop tags (`#link`, `#cname`, `#c_struct`, `#align`, `#export`), header-backed `extern <header.h>` and local `extern "file.h"` blocks, namespaced `extern import c { ... }`, headerless `extern` declarations, C variadics (`...`), opaque pointers, and C callbacks.

## Tinoc's Five C-Interop Tags

Every C boundary detail is expressed with one of five explicit tags:

| Tag | What it does |
|---|---|
| `#link "lib"` | Links a native library (for example `#link "m"` passes `-lm` to the linker) |
| `#cname "sym"` | Maps a Tinoc procedure or global to a different C symbol name (avoids keyword clashes or renames C symbols) |
| `#c_struct` | Emits C's tagged `struct Name` (or `union Name`) instead of `typedef struct ... Name;` so it matches C headers that declare `struct Foo` without a `typedef` |
| `#align N` | Forces explicit byte alignment (`N` must be a power of 2; introduced in [Chapter 14](/chapters/14-structs-and-data-layout/)) |
| `#export` / `#export "name"` | Exports a procedure or global (private or `pub`; disallowed only on `main`) with an unmangled C symbol name so C code can link and call it |

## C Primitive Types and Header-Backed `extern` Blocks

To call C functions from a standard or installed header, wrap their declarations in `extern <header.h> { ... }` (optionally prefixed with `pub` or `pkg` so other Tinoc modules can use them). Inside an `extern` block you can declare `proc`, `const`, `mut`, `struct`, opaque `struct Name;`, and `union` items.

Tinoc maps every standard C primitive type directly:

- `c_char`, `c_short`, `c_ushort`, `c_int`, `c_uint`, `c_long`, `c_ulong`, and `va_list` match the target platform's C ABI types.
- `c_str` represents a null-terminated C string (`const char *`), while Tinoc's `str` is a length-prefixed UTF-8 slice (`{ ptr, len }`).
- `*T` / `*mut T` and `[*]T` / `[*]mut T` map to single and multi-element C pointers (from [Chapter 16](/chapters/16-references-and-raw-pointers/) and [Chapter 17](/chapters/17-multi-pointers-and-memory-ops/)).

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

Already know C or Rust? When you compile with `--c23`, header-backed `extern <header.h>` blocks emit C23 `static_assert` and `_Generic` signature checks against the real C header so a mismatched return or parameter type fails at compile time instead of causing silent stack corruption.

</div>
</aside>

**Listing 30.1: System headers, `#link "m"`, and `#cname` (`code/ch30/01_c_headers_and_link.tnc`)**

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

## Namespaced `extern import`, Variadics (`...`), `#align`, and Bare `#export`

When you want quick access to C headers without manually declaring every symbol up front, use a **namespaced C import block**:

```tinoc
extern import c {
    <errno.h>;
    <stdlib.h>;
}
```

You can also attach `#link "lib"` or `pub` / `pkg` visibility to an `extern import` block, and mix `<system.h>` with `"local.h"` headers inside it. Because symbols inside `extern import c` come directly from C, Tinoc requires an **explicit target type annotation** whenever you bind a value from `c.` (for example `let cur_errno: c_int = c.errno;` and `let raw_mem: *mut void = c.malloc(64);`).

Tinoc also supports:
- **C variadic functions (`...`)**: `proc snprintf(buf: [*]mut u8, n: usize, fmt: c_str, ...): c_int;`.
- **C constants & globals inside `extern`**: `const EOF: c_int;` or `mut errno: c_int;`.
- **Bare `#export`**: exports a procedure under its exact Tinoc name (without a custom string), and bridges raw C pointers back to Tinoc slices with `ptr[0..len]`.

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

When calling a C variadic function (`printf`, `snprintf`) with `%s`, always pass a `c_str` variable (`let p1: c_str = "Prathmesh";`), **never** a bare Tinoc `str` literal! Inside `...` variadic arguments, bare string literals keep their Tinoc `str` (`{ ptr, len }`) struct type instead of decaying to `const char *`.

</div>
</aside>

**Listing 30.2: `extern import c`, variadic `snprintf`, `#align 16`, `union`, and bare `#export` (`code/ch30/03_extern_import_and_variadic.tnc`)**

```tinoc
import std {
    io;
    string;
}

// 1. Namespaced C header import (`extern import <ns> { ... }`)
extern import c {
    <errno.h>;
    <stdlib.h>;
}

// 2. Header-backed C variadic `snprintf` + C constant `EOF`
extern <stdio.h> {
    const EOF: c_int;
    proc snprintf(buf: [*]mut u8, n: usize, fmt: c_str, ...): c_int;
}

// 3. Explicit alignment (`#align 16`) and C-ABI `union`
#align 16
struct Vec4Aligned {
    x: f32;
    y: f32;
    z: f32;
    w: f32;
}

union IntOrFloat {
    as_i32: i32;
    as_f32: f32;
}

// 4. Bare `#export` (exports under its Tinoc name directly; works on non-pub procs too)
#export
proc tinoc_sum_ptr(ptr: [*]i32, len: usize): i32 {
    let items: []i32 = ptr[0..len];
    mut total: i32 = 0;
    for items -> v {
        total += v;
    }
    return total;
}

proc main(): i32 {
    // Namespaced `extern import c` requires explicit target types
    let raw_mem: *mut void = c.malloc(64);
    if raw_mem != nullptr {
        c.free(raw_mem);
    }
    let cur_errno: c_int = c.errno;

    // Variadic C snprintf into a stack byte buffer (bind c_str for %s!)
    mut buf: [64]u8 = [0; 64];
    let p1: c_str = "Prathmesh";
    let p2: c_str = "Yash";
    let p3: c_str = "Avi";
    let n: c_int = snprintf(@cast([*]mut u8, &raw mut buf[0]), 64, "Team: %s, %s & %s", p1, p2, p3);
    let formatted: str = string.from_cstr(@cast([*]u8, &raw buf[0]));

    let nums: [4]i32 = [10, 20, 30, 40];
    let sum: i32 = tinoc_sum_ptr(nums[0..4].ptr, 4);

    mut u: IntOrFloat = .{ .as_f32 = @cast(f32, 1.0) };
    io.printlnf("Formatted ({} chars): {}", n, formatted);
    io.printlnf("EOF={} | errno={} | sum={}", EOF, cur_errno, sum);
    io.printlnf("alignof(Vec4Aligned)={} | 1.0f32 bits={}", @align_of(Vec4Aligned), u.as_i32);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch30/03_extern_import_and_variadic.tnc
  ╭─[ debug · builtin ]
  ├─ front   15.27 ms  lex · parse · sema · codegen
  ├─ cc       2.45 ms  <jit>
  ╰─ ok      17.72 ms
Formatted (27 chars): Team: Prathmesh, Yash & Avi
EOF=-1 | errno=0 | sum=100
alignof(Vec4Aligned)=16 | 1.0f32 bits=1065353216
```

## Local Quoted Headers (`extern "file.h"`) and Headerless `extern`

When integrating a custom C header in your own repository, use quoted `extern "native_helper.h" { ... }` (optionally `pub extern` or `pkg extern`). If a C library defines `struct NativeBox` without a `typedef`, mark the Tinoc struct `#c_struct` so Tinoc emits `struct NativeBox` in C. For standalone C symbols without a header, use headerless `extern proc ...;`, `extern mut ...;`, or `extern const ...;`.

Given `code/ch30/native_helper.h`:

```c
struct NativeBox {
    int width;
    int height;
};

static inline int native_box_area(struct NativeBox b) {
    return b.width * b.height;
}
```

**Listing 30.3: Local quoted header with `#c_struct` and headerless `extern proc` (`code/ch30/04_local_header_and_headerless.tnc`)**

```tinoc
import std.io;

// Local quoted header (`extern "file.h"`) with tagged `#c_struct`
pub extern "native_helper.h" {
    #c_struct
    struct NativeBox {
        width: c_int;
        height: c_int;
    }
    proc native_box_area(b: NativeBox): c_int;
}

// Headerless `extern proc` with `#cname`
#cname "abs"
extern proc c_abs(x: c_int): c_int;

proc main(): i32 {
    let box_val: NativeBox = .{ .width = 12, .height = 7 };
    let area: c_int = native_box_area(box_val);
    let dist: c_int = c_abs(-42);

    io.printlnf("NativeBox 12x7 area = {}", area);
    io.printlnf("c_abs(-42)          = {}", dist);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch30/04_local_header_and_headerless.tnc
  ╭─[ debug · builtin ]
  ├─ front   14.95 ms  lex · parse · sema · codegen
  ├─ cc       2.25 ms  <jit>
  ╰─ ok      17.20 ms
NativeBox 12x7 area = 84
c_abs(-42)          = 42
```

## Passing Tinoc Callbacks to C and Named `#export`

Many C APIs (such as `qsort`, GUI event loops, and SQLite row handlers) take a C function pointer as a callback. In Tinoc, a procedure type alias like `type CompareFn = proc(a: *void, b: *void): c_int;` (from [Chapter 10](/chapters/10-methods-and-fn-pointers/)) is directly ABI-compatible with a C function pointer.

And if a C program or shared library needs to call *your* Tinoc procedure under a custom C symbol name, attach `#export "c_symbol_name"`.

**Listing 30.4: Sorting with C `qsort` callback and `#export` (`code/ch30/02_c_callbacks_and_export.tnc`)**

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

## Opaque C Types and the Classic Value Mistake

Many C libraries hide internal struct fields behind an **opaque type** — you only ever hold a pointer to it (`*mut FILE`, `*mut sqlite3`). Declare an opaque struct with a semicolon and no body:

```tinoc
extern <stdio.h> {
    struct FILE;
    proc fopen(path: c_str, mode: c_str): *mut FILE;
    proc fclose(stream: *mut FILE): c_int;
}
```

Because the compiler does not know the size or fields of an opaque C struct, you can pass `*FILE` and `*mut FILE`, but you can **never** allocate or construct a `FILE` by value.

**Listing 30.5: Attempting to construct an opaque C struct by value (`code/ch30/fail_01_opaque_by_value.tnc`)**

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

Compiler error:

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
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Whenever you wrap a C library in Tinoc, put all raw `extern` declarations inside a private or dedicated `ffi.tnc` module and expose a safe Tinoc API (using `str`, slices, `Option`, error unions, and `defer`) on top. We will use this exact architecture when building full projects in Part VII (starting with [Chapter 31](/chapters/31-project-cli-task-manager/)).

</div>
</aside>

## Integrating C Sources, `pkg-config`, and Cross-Targets

For larger projects that mix Tinoc and C files, you do not have to pass every C flag manually on the command line:

- In `tinoc.tncc`, set `build.c_sources`, `build.c_includes`, and `build.pkg_config` so `tinoc build` compiles your C files and queries `pkg-config` automatically.
- Use `target.<triple>` overrides for platform-specific libraries or flags, or add a `build.tnc` script (see [Chapter 42](/chapters/42-build-scripts-caching-and-workspaces/) and [Chapter 43](/chapters/43-cross-compilation-and-sysroots/)).
- When you declare system headers with `extern <...>`, Tinoc wraps them in `#if defined(__has_include)` guards in the emitted C code so cross-compilation to minimal targets like `wasm32-wasi` stays portable.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. In `01_c_headers_and_link.tnc`, declare `ceil(x: f64): f64` and `floor(x: f64): f64` inside `extern <math.h>` and print `ceil(3.2)` and `floor(3.8)` with `io.printlnf`.
2. Add `strcmp(a: c_str, b: c_str): c_int` to `extern <string.h>` in `01_c_headers_and_link.tnc` and compare `"Avi"` against `"Yash"`.
3. In `02_c_callbacks_and_export.tnc`, change `cmp_desc` into `cmp_asc` so the leaderboard sorts from lowest score to highest.
4. Run `tinoc emit code/ch30/02_c_callbacks_and_export.tnc` and search the emitted C file for `tinoc_bonus_points` to see how `#export` emits the C symbol name.

**Practice**

5. Extend `extern import c` in `03_extern_import_and_variadic.tnc` to include `<ctype.h>` and call `c.toupper` with an explicit `c_int` target type.
6. Use `extern <stdio.h>` with opaque `struct FILE`, `fopen`, `fputs`, and `fclose` (with `defer`!) to write `"Hello from C stdio!\n"` to a file inside `os.temp_dir()`, checking for `nullptr` before writing.
7. Add a `#align 16` struct `MatRow { a: f32; b: f32; c: f32; d: f32; }` and verify `@align_of(MatRow) == 16` and `@size_of(MatRow) == 16` using `@assert_eq`.
8. Sort an array of 6 `i32` values using C's `qsort` and print the sorted array with `io.printlnf`.

**Build It**

9. Create a tiny `mod_cmath.tnc` wrapper module that hides `extern <math.h>` and exports safe Tinoc procedures `pub proc hypotenuse(a: f64, b: f64): f64` and `pub proc safe_sqrt(x: f64): Option(f64)` (returning `Option(f64).none()` when `x < 0.0`).
10. Write a C `snprintf` wrapper in Tinoc that formats a floating-point value into a stack `[64]u8` buffer and returns a `str` slice via `string.from_cstr`.
11. Extend `PlayerScore` in `02_c_callbacks_and_export.tnc` so ties in `score` are broken alphabetically by `name` using C's `strcmp`.

**Challenge**

12. Add a second function `native_box_perimeter(struct NativeBox b)` to `code/ch30/native_helper.h`, declare it in `04_local_header_and_headerless.tnc`, and verify it with `@assert_eq`.
13. Write a safe `CFile` wrapper struct in Tinoc around `*mut FILE` with Associated Procedure `CFile.open_write(path: c_str): Option(CFile)` and Receiver Procedures `.write_cstr(s: c_str): bool` and `.close(): void` that sets the inner pointer to `nullptr` to prevent double-close bugs.

</div>
</aside>
{% endraw %}
