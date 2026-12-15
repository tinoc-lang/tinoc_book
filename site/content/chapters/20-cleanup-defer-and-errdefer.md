+++
title = "20. Cleanup: defer and errdefer"
description = "Guarantee leak-free cleanup on every exit path with defer (strict LIFO) and roll back partial work on failure with errdefer."
weight = 20

[extra]
part = 4
part_label = "Part IV · Pointers, Safety & Error Handling"
short_label = "20. Cleanup: defer and errdefer"
+++
{% raw %}
# Chapter 20: Cleanup: `defer` and `errdefer`

When a procedure opens a file, allocates heap memory, or acquires a lock, you must remember to close or free it before leaving. That sounds easy—until you add two `if` statements and three `try` calls! Remembering to copy-paste `free(buf)` before every single `return` is one of the oldest sources of memory leaks in systems programming.

Tinoc solves this with two simple keywords: **`defer`** and **`errdefer`**.

## `defer`: Always Run on Scope Exit (Strict LIFO)

A `defer` statement schedules a line (or a `{ ... }` block) to run automatically when the surrounding block exits—whether by reaching the end, hitting an early `return`, or failing a `try`.

When you register multiple `defer` statements in the same scope, they run in **strict LIFO (Last-In, First-Out)** order—like stacking plates and taking the top plate off first. That way, resource 2 (which might depend on resource 1) is always closed before resource 1!

**Listing 20.1: `defer` LIFO Order on Early and Normal Returns (`code/ch20/01_defer_lifo.tnc`)**

```tinoc
import std.io;

proc run_steps(stop_early: bool): void {
    io.println("open step 1");
    defer io.println("close step 1 (runs last)");

    io.println("open step 2");
    defer io.println("close step 2 (runs first)");

    if stop_early {
        io.println("returning early!");
        return;
    }

    io.println("open step 3");
    defer io.println("close step 3");
    io.println("normal work done");
}

proc main(): i32 {
    io.println("--- Early return ---");
    run_steps(true);

    io.println("--- Full run ---");
    run_steps(false);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch20/01_defer_lifo.tnc
  ╭─[ debug · builtin ]
  ├─ front    8.85 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      10.95 ms
--- Early return ---
open step 1
open step 2
returning early!
close step 2 (runs first)
close step 1 (runs last)
--- Full run ---
open step 1
open step 2
open step 3
normal work done
close step 3
close step 2 (runs first)
close step 1 (runs last)
```

Notice two crucial details in the early-return trace:

1. `close step 3` did **not** run because execution returned before reaching `defer io.println("close step 3")`.
2. `close step 2` ran before `close step 1`—strict LIFO!

## `errdefer`: Clean Up ONLY on Error

What if your procedure allocates a buffer and wants to **return** it to the caller?

- You **cannot** use plain `defer mem.free_raw(buf);`, because that would free the buffer right before handing it to the caller!
- Yet if a later `try` fails before `return buf;`, you **must** free `buf` or it leaks forever!

That is exactly what **`errdefer`** is for:

- If the procedure exits with an **error** (`return .Err` or a failing `try`), every registered `errdefer` runs in LIFO order.
- If the procedure exits with **success**, none of the `errdefer` statements run, and ownership transfers cleanly to the caller.
- You can even capture the error with **`errdefer -> e { ... }`** to log `@error_name(e)`!

**Listing 20.2: Leak-Free Setup with `errdefer` and Error Capture (`code/ch20/02_errdefer_cleanup.tnc`)**

```tinoc
import std.io;
import std.mem;

enum SetupErr : error {
    InvalidSize,
    AuthFailed,
}

proc check_auth(ok: bool): SetupErr!void {
    if !ok {
        return .AuthFailed;
    }
    return;
}

proc create_buffer(size: usize, auth_ok: bool): SetupErr!*mut void {
    if size == 0 {
        return .InvalidSize;
    }

    let buf: *mut void = mem.alloc_raw(size);
    // Runs ONLY if a later step returns an error — frees buf to prevent leaks!
    errdefer {
        io.println("  [errdefer] freeing buffer due to setup failure");
        mem.free_raw(buf);
    }

    errdefer -> e {
        io.println("  [errdefer] setup failed with: ", @error_name(e));
    }

    try check_auth(auth_ok);

    // On success, errdefers do NOT run; ownership transfers to caller
    return buf;
}

proc main(): i32 {
    io.println("Case 1: failing setup");
    let _b1 = create_buffer(64, false) catch -> e {
        io.println("caller caught: ", @error_name(e));
        io.println("Case 2: successful setup");
        let b2 = create_buffer(64, true) catch {
            return 1;
        };
        defer {
            io.println("  [defer] caller freeing owned buffer");
            mem.free_raw(b2);
        }
        io.println("caller received valid buffer!");
        return 0;
    };
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch20/02_errdefer_cleanup.tnc
  ╭─[ debug · builtin ]
  ├─ front   13.60 ms  lex · parse · sema · codegen
  ├─ cc       2.80 ms  <jit>
  ╰─ ok      16.40 ms
Case 1: failing setup
  [errdefer] setup failed with: AuthFailed
  [errdefer] freeing buffer due to setup failure
caller caught: AuthFailed
Case 2: successful setup
caller received valid buffer!
  [defer] caller freeing owned buffer
```

Look at Case 1 vs. Case 2: on failure, `errdefer` logged `AuthFailed` and freed `buf` automatically in LIFO order. On success, `errdefer` stayed silent, and the caller's `defer` freed `b2` when `main` returned!

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Write your `defer` or `errdefer` **on the very next line** after acquiring a resource (like `let buf = ...; defer buf.deinit();`). Keeping acquire and release together makes leaks almost impossible to miss during code review.

</div>
</aside>

## Common Compile-Time Mistake: `errdefer` in a Non-Fallible Procedure

`errdefer` only makes sense inside a procedure whose return type is an error union (`E!T` or `E!void`). Putting it in a plain `void` or `i32` procedure is caught at compile time.

**Listing 20.3: Intentionally Failing — `errdefer` in a `void` Procedure (`code/ch20/fail_01_errdefer_non_fallible.tnc`)**

```tinoc
import std.io;

// Compile error: errdefer can only be used inside a procedure returning an error union
proc non_fallible(): void {
    errdefer io.println("never valid here");
    io.println("hello");
}

proc main(): i32 {
    non_fallible();
    return 0;
}
```

Compiler error:

```text
error[SEMA]: 'errdefer' can only be used inside a procedure returning an error union
  ╭─[ code/ch20/fail_01_errdefer_non_fallible.tnc:5:5 ]
  │
4 │ proc non_fallible(): void {
5 │     errdefer io.println("never valid here");
  │     ^^^^^^^^ 'errdefer' can only be used inside a procedure returning an error union
  ╰─
```

With Part IV complete, you now master Tinoc's entire safety and cleanup toolkit: `&T`, `*T`, `[*]T`, `Option($T)`, `Err!T`, `try`, `catch`, `defer`, and `errdefer`. In **Part V** ([Chapter 21](/chapters/21-generic-procedures-and-types/)), we unlock **Generics, Compile-Time Code, and Explicit Allocators**!

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Write a procedure with three `defer io.println(...)` lines (`"A"`, `"B"`, `"C"`) and verify they print in `"C"`, `"B"`, `"A"` order.
2. Put a `defer` inside an `if true { ... }` block and verify it runs when the `if` block ends—*before* the rest of the procedure!
3. Put a `defer` inside a `for` loop running 3 times and observe it running at the end of **each** iteration.
4. Allocate 128 bytes with `mem.alloc_raw(128)` and pair it immediately with `defer mem.free_raw(p);`.

**Practice**

5. Write a fallible procedure `load_two(fail_second: bool): SetupErr!i32` that logs `"init 1"` (with `errdefer io.println("rollback 1")`) and `"init 2"` (with `errdefer io.println("rollback 2")`), then test both `true` and `false`.
6. Combine `defer` and `errdefer` in the same fallible procedure and trace the exact order they print on failure vs. success.
7. Write a procedure that uses `errdefer -> e` to print `@error_name(e)` whenever any of 3 `try` calls fail.
8. Wrap a `String` from `std.collections.string` ([Chapter 13](/chapters/13-strings-bytes-and-utf8/)) with `defer s.deinit();` and push two strings into it.

**Build It**

9. **Scoped Timer Logger:** Write a procedure `work(n: i32): void` that prints `"enter work"` and immediately schedules `defer io.println("exit work")`, with 3 different early-return branches—confirm `"exit work"` prints on every single branch.
10. **Two-Buffer Transaction:** Write `alloc_pair(fail_mid: bool): SetupErr!void` that allocates `buf_a` with `errdefer mem.free_raw(buf_a)`, checks `fail_mid`, allocates `buf_b` with `errdefer mem.free_raw(buf_b)`, and frees both on success with `defer`.
11. **Temporary State Restorer:** Pass `mut debug_mode: bool` by `&mut bool`, set it to `true` inside a procedure, and use `defer` to restore its previous value automatically on exit.

**Challenge**

12. **Nested Scope Trace:** Write a procedure with outer, middle, and inner `{ ... }` blocks—each registering a `defer`—and predict the exact output before running it.
13. **Simulated File Copy:** Write `copy_mock(src_ok: bool, dst_ok: bool, write_ok: bool): SetupErr!void` using `defer` to close opened handles and `errdefer` to delete the partial destination file only if writing fails.

</div>
</aside>
{% endraw %}
