+++
title = "18. Missing Values: Option($T)"
description = "Represent optional or missing values safely with std.option.Option($T) instead of magic numbers or unchecked null pointers."
weight = 18

[extra]
part = 4
part_label = "Part IV · Pointers, Safety & Error Handling"
short_label = "18. Missing Values: Option($T)"
+++
{% raw %}
# Chapter 18: Missing Values: `Option($T)`

Imagine writing a search procedure `find_even(xs: []i32)` that looks for the first even number in a slice. What should it return if every number in the slice is odd?

In older languages, people often returned magic numbers like `-1` or `0`—but `-1` and `0` might be valid data! Or they returned a nullable pointer, and callers forgot to check for `nullptr`.

Tinoc solves this cleanly with **`Option($T)`** from `std.option`.

## How `Option($T)` Works

`Option($T)` is a generic struct (we will build our own generic structs in [Chapter 21](/chapters/21-generic-procedures-and-types/)) that explicitly holds **either**:

- **Some value:** `Option(i32).some(12)`
- **No value:** `Option(i32).none()`

Importing `import std.option.*;` brings `Option` straight into scope (or you can import `import std.option;` and write `option.Option(i32)`).

You already met `Option` in the standard library: `slice.binary_search`, `slice.min_val`, `string.strip_prefix`, and `SplitIter.next` all return `Option(...)`!

### Essential `Option` Associated and Receiver Procedures

- **Creating:** `Option(T).some(val)`, `Option(T).none()`, `Option(T).from_ptr(p)` (turns `nullptr` into `none`, valid `*T` into `some(p.*)`)
- **Checking:** `.is_some()`, `.is_none()`
- **Extracting:** `.unwrap()` (extracts value—only call when you know it is `some`!), `.unwrap_or(fallback)` (returns value or `fallback`)

**Listing 18.1: `Option($T)` Basics and `from_ptr` (`code/ch18/01_option_basics.tnc`)**

```tinoc
import std.io;
import std.option.*;

proc find_even(xs: []i32): Option(i32) {
    for mut i: usize = 0; i < xs.len; i += 1 {
        if xs[i] % 2 == 0 {
            return Option(i32).some(xs[i]);
        }
    }
    return Option(i32).none();
}

proc main(): i32 {
    let a: [4]i32 = [3, 7, 12, 9];
    let b: [3]i32 = [1, 5, 9];

    let r1 = find_even(a[..]);
    let r2 = find_even(b[..]);

    io.println("r1 is_some: ", r1.is_some(), ", value: ", r1.unwrap_or(-1));
    io.println("r2 is_none: ", r2.is_none(), ", fallback: ", r2.unwrap_or(-1));

    // Safely wrap a nullable raw pointer into an Option
    let x: i32 = 42;
    let p_ok: *i32 = @cast(*i32, &x);
    let p_null: *i32 = nullptr;

    let o_ok = Option(i32).from_ptr(p_ok);
    let o_null = Option(i32).from_ptr(p_null);
    io.println("from_ptr valid: ", o_ok.unwrap_or(0));
    io.println("from_ptr null:  ", o_null.unwrap_or(0));
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch18/01_option_basics.tnc
  ╭─[ debug · builtin ]
  ├─ front   11.20 ms  lex · parse · sema · codegen
  ├─ cc       2.45 ms  <jit>
  ╰─ ok      13.65 ms
r1 is_some: true, value: 12
r2 is_none: true, fallback: -1
from_ptr valid: 42
from_ptr null:  0
```

## Transforming and Updating Options

`Option($T)` also includes handy Receiver Procedures so you can transform, filter, or mutate optional values without writing nested `if` statements:

- `.map(U, fn)` — if `some(x)`, applies `fn(x)` and returns `Option(U).some(fn(x))`; if `none`, stays `none`.
- `.filter(pred)` — keeps `some(x)` only if `pred(x)` is `true`; otherwise turns it into `none`.
- `.or_else(other)` — returns `self` if `some`, otherwise returns `other`.
- `.replace(val)` — (on `mut Option`) stores `some(val)` and returns the previous `Option`.
- `.take()` — (on `mut Option`) moves the value out, leaving `none` behind.
- `.clear()` — sets a `mut Option` to `none`.
- `.eq(other)` — compares two `Option` values for equality.

**Listing 18.2: `Option` Combinators and In-Place Mutation (`code/ch18/02_option_combinators.tnc`)**

```tinoc
import std.io;
import std.option.*;

proc double_it(x: i32): i32 {
    return x * 2;
}

proc is_large(x: i32): bool {
    return x >= 20;
}

proc main(): i32 {
    let start = Option(i32).some(15);

    // Transform with map and keep only values matching filter
    let doubled = start.map(i32, double_it);
    let kept = doubled.filter(is_large);
    let dropped = start.filter(is_large);

    io.println("doubled & kept: ", kept.unwrap_or(0));
    io.println("15 filtered:    ", dropped.is_none());

    // Combine with or_else
    let chosen = dropped.or_else(Option(i32).some(99));
    io.println("or_else result: ", chosen.unwrap());

    // Mutate an Option in place with replace and take
    mut slot = Option(i32).some(10);
    let old = slot.replace(25);
    io.println("replaced old=", old.unwrap(), ", new=", slot.unwrap());

    let taken = slot.take();
    io.println("taken=", taken.unwrap(), ", slot is_none=", slot.is_none());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch18/02_option_combinators.tnc
  ╭─[ debug · builtin ]
  ├─ front   12.05 ms  lex · parse · sema · codegen
  ├─ cc       2.55 ms  <jit>
  ╰─ ok      14.60 ms
doubled & kept: 30
15 filtered:    true
or_else result: 99
replaced old=10, new=25
taken=25, slot is_none=true
```

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

**When should I use `Option($T)` vs. an Error Union (`Err!T`)?**
Use **`Option($T)`** when "nothing found" is a normal, expected outcome and there is only one reason it could be absent (like searching a list or reading an optional setting). Use an **Error Union** ([Chapter 19](/chapters/19-error-unions-try-and-catch/)) when an operation can **fail** and the caller needs to know *why* it failed.

</div>
</aside>

## Common Compile-Time Mistake: Returning a Raw Value as `Option`

Tinoc never silently wraps a plain value into an `Option`—you must call `Option(T).some(...)` explicitly.

**Listing 18.3: Intentionally Failing — Raw Return into `Option` (`code/ch18/fail_01_option_type_mismatch.tnc`)**

```tinoc
import std.io;
import std.option.*;

proc maybe_port(): Option(u16) {
    // Compile error: must wrap in Option(u16).some(8080), not return raw u16
    return 8080;
}

proc main(): i32 {
    io.println(maybe_port().unwrap_or(80));
    return 0;
}
```

Compiler error:

```text
error[TYPE]: return type mismatch
  ╭─[ code/ch18/fail_01_option_type_mismatch.tnc:6:12 ]
  │
4 │ proc maybe_port(): Option(u16) {
  │ ─┬──
  │  ╰── procedure declared here
6 │     return 8080;
  │            ^^^^ has type 'i32', expected 'Option(u16)'
  │
  ├─ found:    i32
  ╰─ expected: Option(u16)
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

Calling `.unwrap()` on an `Option` that is `none` aborts your program! Always check `.is_some()` first, or use `.unwrap_or(default)` whenever a safe fallback exists.

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Create an `Option(str).some("Tinoc")` and an `Option(str).none()`, and print `.unwrap_or("unknown")` for both.
2. Write `first_item(xs: []i32): Option(i32)` that returns `none` if `xs.len == 0` and `some(xs[0])` otherwise.
3. Use `.eq` to check whether `Option(i32).some(5)` equals `Option(i32).some(5)` and whether `none` equals `none`.
4. Create a `mut opt = Option(i32).some(7);`, call `opt.clear()`, and verify `opt.is_none()` is `true`.

**Practice**

5. Write `safe_index(xs: []i32, idx: usize): Option(i32)` that returns `some(xs[idx])` if `idx < xs.len`, else `none`.
6. Write `find_last_positive(xs: []i32): Option(i32)` that scans from the end of the slice and returns the last value `> 0`.
7. Use `.map` with a helper `square(x: i32): i32` on both `Option(i32).some(6)` and `Option(i32).none()`.
8. Chain `.filter` and `.or_else` so an `Option(i32)` only keeps values between `1` and `100`, falling back to `Option(i32).some(50)`.

**Build It**

9. **Optional Config Lookup:** Store 3 key/value pairs in a `[3]Entry` struct array (`struct Entry { key: str; val: i32; }`) and write `lookup(entries: []Entry, key: str): Option(i32)`.
10. **One-Shot Slot:** Build a `struct Mailbox { msg: Option(str); }` with Receiver Procedures `put(s: str): Option(str)` (using `.replace`) and `receive(): Option(str)` (using `.take`).
11. **Second Largest:** Write `second_largest(xs: []i32): Option(i32)` that returns `none` if the slice has fewer than 2 distinct values, or `some(...)` with the second-largest value.

**Challenge**

12. **Safe Middle Element:** Write `middle_or_none(xs: []i32): Option(i32)` that returns the exact middle element only if `xs.len` is odd and non-zero, else `none`.
13. **Pointer-to-Option Pipeline:** Combine `Option(i32).from_ptr(p)` with `.filter` and `.map` to safely read a nullable `*i32`, keep only non-negative numbers, and double them—all without writing a single `if` statement!

</div>
</aside>
{% endraw %}
