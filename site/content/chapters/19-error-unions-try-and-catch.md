+++
title = "19. Error Unions: Err!T, try, and catch"
description = "Declare typed error enums, return fallible E!T and E!void values, propagate errors with try, and handle every case with catch."
weight = 19

[extra]
part = 4
part_label = "Part IV · Pointers, Safety & Error Handling"
short_label = "19. Error Unions: Err!T, try, and catch"
+++
{% raw %}
# Chapter 19: Error Unions: `Err!T`, `try`, and `catch`

Real programs run into problems all the time: dividing by zero, reading a missing file, or receiving bad user input.

Tinoc does **not** use hidden exceptions that secretly jump across call stacks. Instead, Tinoc uses **Error Unions** (`Err!T`)—errors are ordinary, fast return values that the compiler **forces** you to handle!

## Defining Error Enums and Returning `Err!T`

First, define an **error enum** with `: error`:

```tinoc
enum MathErr : error {
    DivByZero,
    NegativeInput,
}
```

Under the hood, the compiler starts error enum values at `1` (reserving `0` for "no error" so `Err!void` compiles down to a single fast integer!).

A fallible procedure's return type puts the error enum before `!` and the success type after `!`:

- `MathErr!i32` — returns either a `MathErr` variant (like `return .DivByZero;`) or an `i32` (like `return a / b;`).
- `MathErr!void` — returns either a `MathErr` variant or plain `return;` on success.

## Propagating Errors with `try`

Inside a procedure that returns the same error enum, prefix any fallible call with **`try`**:

```tinoc
try check_positive(total);
let avg: i32 = try safe_div(total, count);
```

If the call succeeds, `try` unwraps the value and continues. If it fails, `try` immediately returns that error to the caller!

You can also print any error's name at runtime with **`@error_name(e)`**.

**Listing 19.1: Error Enums, `Err!T`, `Err!void`, and `try` (`code/ch19/01_error_unions_and_try.tnc`)**

```tinoc
import std.io;

enum MathErr : error {
    DivByZero,
    NegativeInput,
}

proc safe_div(a: i32, b: i32): MathErr!i32 {
    if b == 0 {
        return .DivByZero;
    }
    return a / b;
}

proc check_positive(n: i32): MathErr!void {
    if n < 0 {
        return .NegativeInput;
    }
    return;
}

// Uses `try` to propagate any error straight back to the caller
proc average_positive(total: i32, count: i32): MathErr!i32 {
    try check_positive(total);
    let avg: i32 = try safe_div(total, count);
    return avg;
}

proc main(): i32 {
    let ok = average_positive(100, 4) catch -> e {
        io.println("unexpected error: ", @error_name(e));
        return 1;
    };
    io.println("average_positive(100, 4) = ", ok);

    let r_zero = average_positive(100, 0) catch -> e {
        io.println("caught error: ", @error_name(e));
        return 0;
    };
    io.println("unreachable: ", r_zero);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch19/01_error_unions_and_try.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.45 ms  lex · parse · sema · codegen
  ├─ cc       2.20 ms  <jit>
  ╰─ ok      11.65 ms
average_positive(100, 4) = 25
caught error: DivByZero
```

## All Five `catch` Forms

When you want to **handle** an error instead of forwarding it with `try`, use **`catch`**. Tinoc gives you five clean forms:

1. **Inline fallback value:** `expr catch 80`
2. **Inline fallback expression with error capture (`-> e`):** `expr catch -> e default_for(e)`
3. **Multi-statement block with capture:** `expr catch -> e { ... return 1; }`
4. **Multi-statement block without capture:** `expr catch { return 1; }`
5. **Explicitly ignoring an `Err!void` error:** `notify() catch {};`

**Listing 19.2: Every `catch` Form in Action (`code/ch19/02_all_catch_forms.tnc`)**

```tinoc
import std.io;

enum ConfigErr : error {
    MissingKey,
    BadValue,
}

proc load_port(raw: i32): ConfigErr!i32 {
    if raw == 0 {
        return .MissingKey;
    }
    if raw < 0 {
        return .BadValue;
    }
    return raw;
}

proc notify_ready(ok: bool): ConfigErr!void {
    if !ok {
        return .BadValue;
    }
    return;
}

proc default_for(e: ConfigErr): i32 {
    switch e {
        .MissingKey => return 8080;
        .BadValue   => return 3000;
    }
}

proc main(): i32 {
    // 1. Inline fallback value
    let p1: i32 = load_port(0) catch 80;
    io.println("1. inline fallback:      ", p1);

    // 2. Inline fallback expression with error capture
    let p2: i32 = load_port(-5) catch -> e default_for(e);
    io.println("2. capture expression:   ", p2);

    // 3. Multi-statement catch block with capture
    let p3: i32 = load_port(9000) catch -> e {
        io.println("failed: ", @error_name(e));
        return 1;
    };
    io.println("3. success value:        ", p3);

    // 4. Handling E!void with capture
    notify_ready(false) catch -> e {
        io.println("4. void error handled:   ", @error_name(e));
    };

    // 5. Explicitly ignoring an E!void error
    notify_ready(false) catch {};
    io.println("5. ignored cleanly");
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch19/02_all_catch_forms.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.80 ms  lex · parse · sema · codegen
  ├─ cc       2.25 ms  <jit>
  ╰─ ok      12.05 ms
1. inline fallback:      80
2. capture expression:   3000
3. success value:        9000
4. void error handled:   BadValue
5. ignored cleanly
```

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

**Already know Zig or Rust?** Tinoc's `E!T`, `try`, and `catch -> e` feel very close to Zig's error unions and Rust's `Result<T, E>` + `?`, with zero heap allocation and zero exception tables.

</div>
</aside>

## Common Compile-Time Mistake: Ignoring an Error Union

In C, it is easy to forget to check an error code. In Tinoc, calling a procedure that returns `Err!T` or `Err!void` without handling it is a **compile-time error**!

**Listing 19.3: Intentionally Failing — Unhandled Error Union (`code/ch19/fail_01_unhandled_error.tnc`)**

```tinoc
import std.io;

enum NetErr : error {
    Timeout,
}

proc ping(): NetErr!void {
    return .Timeout;
}

proc main(): i32 {
    // Compile error: fallible call must be handled with `try` or `catch`
    ping();
    io.println("done");
    return 0;
}
```

Compiler error:

```text
error[SEMA]: error union value must be handled
   ╭─[ code/ch19/fail_01_unhandled_error.tnc:13:5 ]
   │
12 │     // Compile error: fallible call must be handled with `try` or `catch`
13 │     ping();
   │     ^^^^^^ error union value must be handled
   │
   ├─ found:    NetErr!void
   ╰─ help:     handle with 'try', 'catch', or assign to a variable
```

If you truly want to ignore an error on purpose, write `ping() catch {};` so future readers know it was intentional.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Define `enum ParseAgeErr : error { Negative, TooOld }` and a procedure `validate_age(n: i32): ParseAgeErr!i32` that rejects `< 0` and `> 150`.
2. Call `validate_age(-5)` with an inline fallback `catch 0` and print the result.
3. Call `validate_age(200)` with `catch -> e { io.println(@error_name(e)); return 0; }`.
4. Write a `ParseAgeErr!void` procedure `ensure_adult(n: i32)` and call it with `catch -> e`.

**Practice**

5. Write `safe_mod(a: i32, b: i32): MathErr!i32` and a caller `ratio_and_mod` that uses `try` on both `safe_div` and `safe_mod`.
6. Define `enum WithdrawErr : error { NonPositive, InsufficientFunds }` and write `withdraw(bal: &mut i64, amt: i64): WithdrawErr!i64`.
7. Use `switch e` inside a helper procedure to turn each `WithdrawErr` variant into a human-friendly sentence, and call it with `catch -> e`.
8. Parse `"not-a-number"` with `string.parse_i64` ([Chapter 13](/chapters/13-strings-bytes-and-utf8/)) and catch the `ParseErr` to print `@error_name(e)`.

**Build It**

9. **Username Validator:** Define `enum NameErr : error { Empty, TooShort, HasSpace }`. Write `check_username(s: str): NameErr!str` that validates all three rules and returns `s` on success.
10. **Multi-Step Pipeline:** Write three fallible procedures (`step1`, `step2`, `step3`) sharing one error enum, chain them with `try` inside `run_pipeline`, and test both success and failure at each step.
11. **Safe Array Element Update:** Write `set_at(xs: []mut i32, idx: usize, val: i32): BoundsErr!void` returning `.OutOfBounds` when `idx >= xs.len`.

**Challenge**

12. **Hex Digit Decoder:** Define `enum HexErr : error { InvalidChar }` and write `hex_byte(hi: u8, lo: u8): HexErr!u8` using a `try`-chained helper `hex_nibble(b: u8): HexErr!u8`.
13. **Error-Collecting Loop:** Loop over an array of 5 candidate port numbers `[80, 0, -3, 443, 8080]`, call `load_port` on each with `catch -> e`, count how many succeeded vs. failed, and print both counts.

</div>
</aside>
{% endraw %}
