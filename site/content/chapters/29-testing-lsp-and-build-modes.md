+++
title = "Chapter 29: Testing, Formatting, LSP, and Build Modes"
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

Tinoc bundles all of these tools directly into the `tinoc` executable: `#test` blocks with `tinoc test`, `tinoc fmt`, `tinoc lsp`, `tinoc emit`, and four build/backend flags (`--debug`, `--release`, `--fast`, `--cc`).

## Built-In Unit Tests (`#test` and `std.testing`)

In Tinoc, tests live right next to the code they verify (or inside a `tests/` folder configured in `tinoc.tncc`). Attach `#test "description"` above any zero-argument `void` procedure:

```tinoc
#test "weighted_score computes base*2 + bonus"
proc test_weighted_score(): void {
    testing.expect_eq(weighted_score(40, 15), 95);
}
```

When you run `tinoc run` or `tinoc build`, `#test` procedures are stripped out so they add zero weight to your production binary. When you run `tinoc test`, the compiler builds a test runner, executes every `#test` procedure, reports timing for each case, and exits non-zero if any assertion fails.

`std.testing` provides focused assertion helpers:

| Helper | Checks that... |
|---|---|
| `testing.expect(cond)` / `expect_true` / `expect_false` | Boolean condition holds |
| `testing.expect_eq(a, b)` / `expect_ne(a, b)` | Values are equal / not equal |
| `testing.expect_lt` / `le` / `gt` / `ge` | Ordered numeric comparisons hold |
| `testing.expect_approx(a, b, eps)` | Floats match within `eps` |
| `testing.expect_str_eq` / `ne` / `contains` / `starts_with` / `ends_with` | String expectations hold |
| `testing.expect_slice_eq(a, b)` | Two slices have equal lengths and elements |
| `testing.expect_some(opt)` / `expect_none(opt)` | `Option($T)` is `Some` (and returns the value) or `None` |
| `testing.expect_null(p)` / `expect_not_null(p)` | Raw pointer is null or non-null |

Even better: pair `#test` with `mem.TrackingAllocator` from [Chapter 24](/chapters/24-arenas-buffers-pools-tracking/) to turn memory leaks into automatic test failures!

Let us examine `code/ch29/01_unit_tests.tnc`:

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

Running it as a normal program (`tinoc run code/ch29/01_unit_tests.tnc`):

```text
tinoc[RUN]: code/ch29/01_unit_tests.tnc
  ╭─[ debug · builtin ]
  ├─ front   10.06 ms  lex · parse · sema · codegen
  ├─ cc       2.19 ms  <jit>
  ╰─ ok      12.25 ms
Scores — Prathmesh: 95, Yash: 92, Avi: 90
```

Running its test suite (`tinoc test code/ch29/01_unit_tests.tnc`):

```text
tinoc[TEST]: code/ch29/01_unit_tests.tnc
  ├─ ✓ weighted_score computes base*2 + bonus   0.00 ms
  ├─ ✓ find_bonus matches team names          0.00 ms
  ├─ ✓ TrackingAllocator detects zero leaks   0.02 ms
  ╰─ ok  3/3 passed (0.09 ms)
```

You can also narrow a large test suite with `--filter <substring>` (for example, `tinoc test --filter bonus`) or include tests inside imported modules with `tinoc test --all`.

## Build Modes, C Backends, and Assertions

Tinoc compiles your code to clean C11 (default, or C23 with `--c23`) and hands it to a C backend. You choose how aggressively to optimize using three build mode flags:

| Flag | Optimization | When to use it |
|---|---|---|
| `--debug` *(default)* | Unoptimized + debug info | Daily coding, fast compile times, full `@assert` checks |
| `--release` | `-O2 -DNDEBUG` | Shipping binaries and realistic performance checks |
| `--fast` | `-O3 -DNDEBUG` | Maximum speed for CPU-heavy benchmarks |

You can also inspect or switch the backend at any time:

- `--cc builtin` (default): embedded `libtcc` JIT for instant `tinoc run` (no cached binary written).
- `--cc clang` or `--cc gcc`: ahead-of-time native binaries with full `-O2`/`-O3` optimization.
- `tinoc emit file.tnc -o out.c` (or `tinoc build --keep-c`): inspect the generated C11 source directly — great for learning or debugging!

Inside procedures, `@assert(cond)` and `@assert_eq(a, b)` verify invariants during development. Look at `code/ch29/02_assertions_and_modes.tnc`:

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
<div class="callout-title">Watch Out</div>
<div class="callout-body">

Use `@assert` for programmer bugs ("this should never happen"), not for validating untrusted user input or file I/O. For user or file failures, always return an `Option($T)` or an error union (`Err!T`) so your program handles them cleanly in both `--debug` and `--release` builds.

</div>
</aside>

## Formatting (`tinoc fmt`) and Editor Support (`tinoc lsp`)

Consistent style stops pointless formatting debates in code reviews:

- `tinoc fmt` formats all `.tnc` files in your project in place.
- `tinoc fmt --check` exits non-zero if any file needs formatting (ideal for CI pipelines).
- `tinoc fmt --style modern` (default) vs `tinoc fmt --style classic` lets teams pick their preferred brace/spacing style, configurable in `tinoc.tncc`.
- `tinoc fmt --stdin` reads from standard input and writes formatted Tinoc to standard output for editor plugins.

For IDE integration, `tinoc lsp` launches the built-in Tinoc Language Server over stdio. Out of the box it provides live diagnostics, hover types, go-to-definition, type definition, find references, document and workspace symbols, rename refactoring, signature help, inlay hints, quick-fix code actions, completions (triggered on `.`, `@`, `#`, and `$`), call/type hierarchy, folding ranges, semantic tokens, and document formatting.

## Common Compile-Time Mistake: Giving a `#test` Procedure Parameters

Every `#test` procedure must have the exact signature `proc name(): void`. If you accidentally add a parameter or a non-`void` return type, the compiler catches it immediately. Look at `code/ch29/fail_01_bad_test_signature.tnc`:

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

Exact compiler diagnostic:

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

<aside class="callout callout-try-it">
<div class="callout-title">Try It Yourself</div>
<div class="callout-body">

### Exercises

### Warm-Up
1. Run `tinoc test code/ch29/01_unit_tests.tnc` and then run `tinoc test --filter leaks code/ch29/01_unit_tests.tnc` to see filtering in action.
2. Add a fourth `#test` to `01_unit_tests.tnc` checking that `find_bonus("Avi")` returns `10`.
3. Run `tinoc emit code/ch29/02_assertions_and_modes.tnc` and skim the generated C11 `main` function.
4. Run `tinoc fmt --check code/ch29/02_assertions_and_modes.tnc` to verify formatting.

### Practice
5. Intentionally remove `ta.free_slice(buf);` in a copy of `01_unit_tests.tnc` and run `tinoc test` to watch `TrackingAllocator` catch the leak.
6. Write a `#test` that uses `testing.expect_slice_eq` to verify a slice-reversing procedure on `[1, 2, 3, 4]`.
7. Write a `#test` that uses `testing.expect_approx` to verify `math.sqrt(2.0) * math.sqrt(2.0)` is within `0.00001` of `2.0`.
8. Build `02_assertions_and_modes.tnc` with `--debug` and `--release --cc gcc` (or `clang`), and compare the binary sizes in `tinoc-out/`.

### Build It
9. Create a small string-helper module with `count_vowels(s: str): usize` and write at least 5 `#test` cases covering empty strings, uppercase letters, and names (`"Prathmesh"`, `"Yash"`, `"Avi"`).
10. Write a `Vec(i32)` test suite wrapped in `TrackingAllocator` that tests `push`, `pop`, and `clear`, asserting zero leaked bytes at the end of every test.
11. Write a small `fail_` file where a `#test` procedure returns `i32` instead of `void`, run `tinoc check`, and record the exact diagnostic.

### Challenge
12. Build a benchmark comparison script that runs a heavy loop (like summing `1..=5_000_000`) under `--debug`, `--release`, and `--fast` using `time.Stopwatch` and prints the speedup with `io.printlnf`.
13. Configure `tinoc lsp` in your favorite editor (Neovim, VS Code, Helix, or Zed) on a small Tinoc project and verify hover types, go-to-definition, and `tinoc fmt` on save.

</div>
</aside>
{% endraw %}
