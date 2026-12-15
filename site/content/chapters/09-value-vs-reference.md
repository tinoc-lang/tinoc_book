+++
title = "9. Pass by Value vs. Pass by Reference"
description = "Understand copying vs. borrowing with &T, &mut T, and explicit .& dereferencing."
weight = 9

[extra]
part = 2
part_label = "Part II · Control Flow & Procedures"
short_label = "9. Pass by Value vs. Pass by Reference"
+++
{% raw %}
# Chapter 9: Pass by Value vs. Pass by Reference

When you pass a variable into a procedure, Tinoc makes a **copy** of its value by default. This is called **pass by value**.

Think of your variable as a house with the number `10` painted on the wall:

- **Pass by value (`x: i32`):** You write `10` on a sticky note and hand the note to the procedure. Even if the procedure erases the sticky note and writes `11`, the real house still says `10`.
- **Pass by reference (`x: &mut i32`):** You write the **house's address** on a piece of paper (`&mut count`). Inside the procedure, `x.&` means "walk to that address and touch the real house."

## Comparing Copy vs. Reference

Tinoc has two reference types (both are always **non-null**—unlike C pointers, a reference always points to a real value):

- **`&T`** — read-only reference (the procedure can look at `x.&`, but cannot change it).
- **`&mut T`** — mutable reference (the procedure can read and modify `x.&`).

At the call site, you must explicitly write `&val` or `&mut val` so anyone reading the call immediately sees whether the procedure can modify `val`.

**Listing 9.1: Pass by Value vs. Pass by Reference (`code/ch09/01_value_vs_ref.tnc`)**

```tinoc
import std.io;

proc add_one_copy(x: i32): void {
    mut copy = x;
    copy += 1;
}

proc add_one_ref(x: &mut i32): void {
    x.& += 1;
}

proc show_ref(x: &i32): void {
    io.printlnf("read-only ref sees: {}", x.&);
}

proc main(): i32 {
    mut count: i32 = 10;

    add_one_copy(count);
    io.printlnf("after add_one_copy: {}", count);

    add_one_ref(&mut count);
    io.printlnf("after add_one_ref:  {}", count);

    show_ref(&count);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch09/01_value_vs_ref.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.45 ms  lex · parse · sema · codegen
  ├─ cc       2.15 ms  <jit>
  ╰─ ok      11.60 ms
after add_one_copy: 10
after add_one_ref:  11
read-only ref sees: 11
```

## Broken Code Before the Fix: Mutating Through `&T`

If a procedure takes a read-only `&i32` and tries to modify `x.&`, Tinoc refuses to compile (`code/ch09/fail_01_mutate_const_ref.tnc`):

```tinoc
import std.io;

proc bad_increment(x: &i32): void {
    x.& += 1; // Compile error: cannot mutate through read-only &i32
}

proc main(): i32 {
    let n: i32 = 5;
    bad_increment(&n);
    io.println(n);
    return 0;
}
```

Running `tinoc check code/ch09/fail_01_mutate_const_ref.tnc` prints:

```text
error[SEMA]: cannot assign to immutable value
  ╭─[ code/ch09/fail_01_mutate_const_ref.tnc:4:5 ]
  │
3 │ proc bad_increment(x: &i32): void {
4 │     x.& += 1; // Compile error: cannot mutate through read-only &i32
  │     ^^^ cannot assign to immutable value
  │     ╰── target here
5 │ }
  ╰─
```

To fix it, change the parameter to `x: &mut i32`, declare `mut n: i32 = 5;`, and pass `&mut n`.

## Classic Uses: `swap` and Out-Parameters

Mutable references let a procedure update two variables in place (`swap`) or fill multiple output variables (`min_max`).

**Listing 9.2: `swap` and Multiple Outputs (`code/ch09/02_swap_and_stats.tnc`)**

```tinoc
import std.io;

proc swap(a: &mut i32, b: &mut i32): void {
    let tmp = a.&;
    a.& = b.&;
    b.& = tmp;
}

proc min_max(a: i32, b: i32, out_min: &mut i32, out_max: &mut i32): void {
    if a < b {
        out_min.& = a;
        out_max.& = b;
    } else {
        out_min.& = b;
        out_max.& = a;
    }
}

proc main(): i32 {
    mut left: i32 = 7;
    mut right: i32 = 20;
    swap(&mut left, &mut right);
    io.printlnf("after swap: left={}, right={}", left, right);

    mut lo: i32 = 0;
    mut hi: i32 = 0;
    min_max(42, 13, &mut lo, &mut hi);
    io.printlnf("min={}, max={}", lo, hi);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch09/02_swap_and_stats.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.40 ms  lex · parse · sema · codegen
  ├─ cc       2.15 ms  <jit>
  ╰─ ok      11.55 ms
after swap: left=20, right=7
min=13, max=42
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

**When to pass by value vs. reference:**
- Small numbers (`i32`, `f64`, `bool`) and `str` views: pass by value unless you need to mutate the caller's variable.
- Large structs ([Chapter 14](/chapters/14-structs-and-data-layout/)): pass by `&T` (read-only) or `&mut T` (modify) so you avoid copying dozens of bytes.

</div>
</aside>

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

In [Chapter 16](/chapters/16-references-and-raw-pointers/), we will compare non-null references (`&T` / `.&`) with nullable raw pointers (`*T` / `.*` / `nullptr`).

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `code/ch09/01_value_vs_ref.tnc` and `code/ch09/02_swap_and_stats.tnc`.
2. Run `tinoc check code/ch09/fail_01_mutate_const_ref.tnc` and fix a copy so it compiles and prints `6`.
3. Try passing `&mut count` when `count` is declared with `let` instead of `mut`. Read the compiler error.

**Practice**

4. Write `double_in_place(x: &mut i32)` that multiplies `x.&` by `2`.
5. Write `clamp_in_place(x: &mut i32, lo: i32, hi: i32)` that updates `x.&` if it is below `lo` or above `hi`.
6. Write `reset_to_zero(a: &mut i32, b: &mut i32)` and verify both variables become `0`.
7. Write `add_to(target: &mut f64, delta: &f64)` using one mutable ref and one read-only ref.

**Build It**

8. Write `div_rem(a: i32, b: i32, q: &mut i32, r: &mut i32)` that fills `q.& = a / b` and `r.& = a % b`.
9. Write `sort_two(a: &mut i32, b: &mut i32)` that swaps `a` and `b` if `a.& > b.&`.
10. Write `sort_three(a: &mut i32, b: &mut i32, c: &mut i32)` by calling your `sort_two` procedure three times.

**Challenge**

11. Write `apply_discount(price_cents: &mut i64, percent: i64): bool` that reduces `price_cents.&` and returns `true` only if `percent` is between `1` and `90`.
12. Explain in 2 sentences why Tinoc makes you write `&mut x` at the *call site* instead of hiding it like C++ references (`int&`).

</div>
</aside>
{% endraw %}
