+++
title = "29. Testing, Formatting, LSP, and Build Modes"
description = "Write built-in #test suites with std.testing, detect leaks with TrackingAllocator, format code with tinoc fmt, use tinoc lsp, and pick the right build mode."
weight = 29

[extra]
part = 6
part_label = "Part VI · Projects, Stdlib, Tooling & C Interop"
short_label = "29. Testing, Formatting, LSP, and Build Modes"
+++
{% raw %}
# Chapter 29: Testing, Formatting, LSP, and Build Modes

Writing code that compiles is only half the job. You also want fast automated tests, consistent formatting, editor diagnostics as you type, and a clear switch between fast debug builds and optimized release binaries.

Tinoc bundles all of these tools directly into the `tinoc` executable: `#test` blocks with `tinoc test`, `tinoc fmt`, `tinoc lsp`, `tinoc emit`, `tinoc -e`, and build/backend flags (`--debug`, `--release`, `--fast`, `--c11`/`--c23`, `--cc`).

## Built-In Unit Tests (`#test` and `std.testing`)

In Tinoc, tests live right next to the code they verify (or inside a `tests/` folder configured in `tinoc.tncc`). Attach `#test "description"` — or bare `#test` (which uses the procedure's own name) — above any standalone zero-argument `void` procedure:

```tinoc
#test "weighted_score computes base*2 + bonus"
proc test_weighted_score(): void {
    testing.expect_eq(weighted_score(40, 15), 95);
}

#test
proc test_quick_check(): void {
    testing.expect_true(2 + 2 == 4);
}
```

Three strict rules apply to `#test` procedures: they take zero parameters, return `void`, and cannot be attached to Associated Procedures, Receiver Procedures, or `extern` procedures.

When you run `tinoc run` or `tinoc build`, `#test` procedures are stripped out so they add zero weight to your production binary. When you run `tinoc test`, the compiler builds a test runner, executes every `#test` procedure, reports timing for each case, and exits non-zero if any assertion fails.

`std.testing` provides focused assertion helpers (exact exported names):

| Helper | Checks that... |
|---|---|
| `expect(cond)`, `expect_true(cond)`, `expect_false(cond)` | Boolean condition holds |
| `expect_eq(a, b)`, `expect_ne(a, b)` | Values are equal / not equal |
| `expect_lt(a, b)`, `expect_le(a, b)`, `expect_gt(a, b)`, `expect_ge(a, b)` | Ordered numeric comparisons hold |
| `expect_approx(a, b, eps)` | Floats match within `eps` |
| `expect_str_eq`, `expect_str_ne`, `expect_str_contains`, `expect_str_starts_with`, `expect_str_ends_with` | String expectations hold |
| `expect_slice_eq(a, b)` | Two slices have equal lengths and elements |
| `expect_some(opt)` / `expect_none(opt)` | `Option($T)` is `Some` (and returns the value) or `None` |
| `expect_null(p)` / `expect_not_null(p)` | Raw pointer is null or non-null |

Even better: pair `#test` with `mem.TrackingAllocator` from [Chapter 24](/chapters/24-arenas-buffers-pools-tracking/) to turn memory leaks into automatic test failures.

**Listing 29.1: Unit tests and leak checking (`code/ch29/01_unit_tests.tnc`)**

```tinoc
import std {
    io;
    mem;
    testing;
}
import std.option.*;

proc weighted_score(base: i32, bonus: i32): i32 {
    return base * 2 + bonus;
}

proc find_bonus(name: str): Option(i32) {
    if name == "Prathmesh" { return Option(i32).some(15); }
    if name == "Yash"      { return Option(i32).some(12); }
    if name == "Avi"       { return Option(i32).some(10); }
    return Option(i32).none();
}

#test "weighted_score computes base*2 + bonus"
proc test_weighted_score(): void {
    testing.expect_eq(weighted_score(40, 15), 95);
    testing.expect_eq(weighted_score(35, 12), 82);
    testing.expect_ne(weighted_score(10, 0), 10);
}

#test "find_bonus matches team names"
proc test_find_bonus(): void {
    let p: i32 = testing.expect_some(find_bonus("Prathmesh"));
    testing.expect_eq(p, 15);
    testing.expect_none(find_bonus("Guest"));
    testing.expect_str_contains("Prathmesh & Yash & Avi", "Yash");
}

#test "TrackingAllocator detects zero leaks"
proc test_no_leaks(): void {
    mut tracker: mem.TrackingAllocator = mem.TrackingAllocator.init(mem.heap_allocator());
    let ta: mem.Allocator = tracker.allocator();

    let buf: []mut i32 = ta.alloc_slice(i32, 4);
    buf[0] = 10;
    buf[3] = 40;
    testing.expect_eq(buf[0] + buf[3], 50);

    ta.free_slice(buf);
    testing.expect_false(tracker.has_leaks());
    testing.expect_eq(tracker.leaked_bytes(), 0);
}

proc main(): i32 {
    let s1: i32 = weighted_score(40, find_bonus("Prathmesh").unwrap_or(0));
    let s2: i32 = weighted_score(40, find_bonus("Yash").unwrap_or(0));
    let s3: i32 = weighted_score(40, find_bonus("Avi").unwrap_or(0));
    io.printlnf("Scores — Prathmesh: {}, Yash: {}, Avi: {}", s1, s2, s3);
    return 0;
}
```

Exact terminal output (`tinoc run code/ch29/01_unit_tests.tnc`):

```text
tinoc[RUN]: code/ch29/01_unit_tests.tnc
  ╭─[ debug · builtin ]
  ├─ front   10.06 ms  lex · parse · sema · codegen
  ├─ cc       2.19 ms  <jit>
  ╰─ ok      12.25 ms
Scores — Prathmesh: 95, Yash: 92, Avi: 90
```

Exact terminal output (`tinoc test code/ch29/01_unit_tests.tnc`):

```text
tinoc[TEST]: code/ch29/01_unit_tests.tnc
  ├─ ✓ weighted_score computes base*2 + bonus   0.00 ms
  ├─ ✓ find_bonus matches team names          0.00 ms
  ├─ ✓ TrackingAllocator detects zero leaks   0.02 ms
  ╰─ ok  3/3 passed (0.09 ms)
```

**Listing 29.2: Bare `#test` and numeric, string, slice, and pointer expectations (`code/ch29/03_testing_assertions_suite.tnc`)**

```tinoc
import std {
    io;
    math;
    testing;
}

// Bare `#test` without a description string uses the procedure name
#test
proc test_numeric_and_float_expectations(): void {
    testing.expect_lt(5, 10);
    testing.expect_le(10, 10);
    testing.expect_gt(20, 15);
    testing.expect_ge(20, 20);
    testing.expect_approx(math.sqrt(2.0) * math.sqrt(2.0), 2.0, 0.0001);
}

#test "string, slice, and pointer expectations"
proc test_str_slice_ptr(): void {
    testing.expect_str_eq("Prathmesh", "Prathmesh");
    testing.expect_str_ne("Yash", "Avi");
    testing.expect_str_starts_with("tinoc-book", "tinoc");
    testing.expect_str_ends_with("tinoc-book", "book");

    let a: [3]i32 = [10, 20, 30];
    let b: [3]i32 = [10, 20, 30];
    testing.expect_slice_eq(a[0..3], b[0..3]);

    let p_null: *i32 = nullptr;
    let val: i32 = 99;
    testing.expect_null(p_null);
    testing.expect_not_null(&raw val);
}

proc main(): i32 {
    io.printlnf("Run `tinoc test code/ch29/03_testing_assertions_suite.tnc` to execute {} test suites!", 2);
    return 0;
}
```

Exact terminal output (`tinoc test code/ch29/03_testing_assertions_suite.tnc`):

```text
tinoc[TEST]: code/ch29/03_testing_assertions_suite.tnc
  ├─ ✓ test_numeric_and_float_expectations    0.00 ms
  ├─ ✓ string, slice, and pointer expectations   0.00 ms
  ╰─ ok  2/2 passed (0.06 ms)
```

You can narrow a large suite with `--filter <str>` (or `--filter=<str>`) and include tests from imported modules with `tinoc test --all`.

## Build Modes, C Backends, and CLI Inspection Flags

Tinoc compiles your code to clean C11 (`--c11`, default) or C23 (`--c23`) and hands it to a C backend. Pick the optimization level with three build mode flags:

| Flag | Optimization | When to use it |
|---|---|---|
| `--debug` *(default)* | Unoptimized + debug info | Daily coding, fast compile times, full `@assert` checks |
| `--release` | `-O2 -DNDEBUG` | Shipping binaries and realistic performance checks |
| `--fast` | `-O3 -DNDEBUG` | Maximum speed for CPU-heavy benchmarks |

Other everyday toolchain flags:

- `--cc builtin` (default): embedded `libtcc` JIT for instant `tinoc run` (no cached binary written); `--cc clang` or `--cc gcc` for ahead-of-time optimized builds.
- `tinoc emit file.tnc -o out.c` (supports `--c11`/`--c23`) or `tinoc build --keep-c`: inspect the generated C source directly.
- `tinoc -e 'proc main(): i32 { return 42; }'`: emit generated C11 for a quick inline snippet right in the terminal.
- `--no-cache` bypasses `.tinoc/` incremental cache; `-std=<path>` overrides `$TINOC_STD`; `-v`/`--verbose` prints the exact backend compiler command and stage timings; `-q`/`--quiet` hides status banners; `-V`/`--version` prints the compiler version.

**Listing 29.3: Runtime invariant checks with `@assert` and `@assert_eq` (`code/ch29/02_assertions_and_modes.tnc`)**

```tinoc
import std.io;

proc normalize_percent(value: i32): i32 {
    @assert(value >= 0);
    if value > 100 {
        return 100;
    }
    return value;
}

proc main(): i32 {
    let prathmesh: i32 = normalize_percent(96);
    let yash: i32      = normalize_percent(120);
    let avi: i32       = normalize_percent(88);

    @assert_eq(prathmesh, 96);
    @assert_eq(yash, 100);
    @assert(avi != 0);

    io.printlnf("Verified scores: Prathmesh={}%, Yash={}%, Avi={}%", prathmesh, yash, avi);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch29/02_assertions_and_modes.tnc
  ╭─[ debug · builtin ]
  ├─ front   10.26 ms  lex · parse · sema · codegen
  ├─ cc       2.21 ms  <jit>
  ╰─ ok      12.47 ms
Verified scores: Prathmesh=96%, Yash=100%, Avi=88%
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

Use `@assert` for programmer bugs ("this should never happen"), not for validating untrusted user input or file I/O. For user or file failures, always return an `Option($T)` or an error union (`Err!T`) so your program handles them safely in both `--debug` and `--release` builds.

</div>
</aside>

## Formatting (`tinoc fmt`) and Editor Support (`tinoc lsp`)

Consistent style stops formatting debates in code reviews:

- `tinoc fmt` formats all `.tnc` files in your project in place.
- `tinoc fmt --check` exits non-zero if any file needs formatting (ideal for CI pipelines).
- `tinoc fmt --style modern` (or shorthand `--modern`, default) vs `tinoc fmt --style classic` (or `--classic`, `--style=classic`) lets teams choose their brace/spacing style, configurable in `tinoc.tncc`.
- `tinoc fmt --stdin` reads from standard input and writes formatted Tinoc to standard output for editor integrations.

For test and build performance, `tinoc test` also accepts `--only-fail` (show only failing tests) and `--include-std` (run standard library tests too). For builds, pass `-j <N>` / `--jobs <N>` for parallel C compilation and `--timings` to inspect per-phase durations using the v2 modular cache (`.tinoc/cache/v2`, covered in [Chapter 42](/chapters/42-build-scripts-caching-and-workspaces/)).

For IDE support, `tinoc lsp` (also accepting `--style <mode>`) launches the built-in Tinoc Language Server over stdio. It includes:

- Live diagnostics, hover types, signature help, inlay hints, and quick-fix code actions.
- Go-to-definition, type definition, find references, document highlights (`documentHighlight`), and document/workspace symbols.
- Rename refactoring (`prepareRename` + rename), completions (triggered on `.`, `@`, `#`, and `$`), and call/type hierarchy.
- Folding ranges, selection ranges (`selectionRange`), code lenses (`codeLens`), semantic tokens (full, delta, and range), document/range formatting (`rangeFormatting`), and workspace file watchers.

## Common Compile-Time Mistake: Giving a `#test` Procedure Parameters

**Listing 29.4: Invalid `#test` signature (`code/ch29/fail_01_bad_test_signature.tnc`)**

```tinoc
import std.testing;

// Error: #test procedures must take zero parameters and return void
#test "invalid test with parameter"
proc test_bad(x: i32): void {
    testing.expect_eq(x, 1);
}

proc main(): i32 {
    return 0;
}
```

Compiler error:

```text
error[SEMA]: '#test' procedure cannot take parameters
  ╭─[ code/ch29/fail_01_bad_test_signature.tnc:5:15 ]
  │
4 │ #test "invalid test with parameter"
5 │ proc test_bad(x: i32): void {
  │               ^^^^^^ '#test' procedure cannot take parameters
6 │     testing.expect_eq(x, 1);
  │
  ╰─ expected: proc test_name(): void
```

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `tinoc test code/ch29/01_unit_tests.tnc` and then run `tinoc test --filter=leaks code/ch29/01_unit_tests.tnc` to see filtering in action.
2. Add a fourth `#test` to `01_unit_tests.tnc` checking that `find_bonus("Avi")` returns `10`.
3. Run `tinoc -e 'proc main(): i32 { return 42; }'` and inspect the emitted C11 output.
4. Run `tinoc fmt --check code/ch29/02_assertions_and_modes.tnc` to verify formatting.

**Practice**

5. Intentionally remove `ta.free_slice(buf);` in a copy of `01_unit_tests.tnc` and run `tinoc test` to watch `TrackingAllocator` catch the leak.
6. Write a bare `#test` (no description string) that uses `testing.expect_slice_eq` to verify a slice-reversing procedure on `[1, 2, 3, 4]`.
7. Write a `#test` that uses `testing.expect_approx` to verify `math.sqrt(2.0) * math.sqrt(2.0)` is within `0.00001` of `2.0`.
8. Build `02_assertions_and_modes.tnc` with `--debug -v` and `--release --cc gcc -v` (or `clang`), and compare the backend commands and binary sizes.

**Build It**

9. Create a small string-helper module with `count_vowels(s: str): usize` and write at least 5 `#test` cases covering empty strings, uppercase letters, and names (`"Prathmesh"`, `"Yash"`, `"Avi"`).
10. Write a `Vec(i32)` test suite wrapped in `TrackingAllocator` that tests `push`, `pop`, and `clear`, asserting zero leaked bytes at the end of every test.
11. Write a small `fail_` file where a `#test` procedure returns `i32` instead of `void`, run `tinoc check`, and record the exact diagnostic.

**Challenge**

12. Build a benchmark comparison script that runs a heavy loop (like summing `1..=5_000_000`) under `--debug`, `--release`, and `--fast` using `time.Stopwatch` and prints the speedup with `io.printlnf`.
13. Configure `tinoc lsp` in your favorite editor (Neovim, VS Code, Helix, or Zed) on a small Tinoc project and verify hover types, go-to-definition, and `tinoc fmt` on save.

</div>
</aside>
{% endraw %}
