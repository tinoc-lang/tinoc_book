+++
title = "3. Variables, Constants, and Casting"
description = "Declare immutable and mutable variables, compile-time constants, and convert types safely."
weight = 3

[extra]
part = 1
part_label = "Part I · Getting Started & First Programs"
short_label = "3. Variables, Constants, and Casting"
+++
{% raw %}
# Chapter 3: Variables, Constants, and Casting

In [Chapter 2](/chapters/02-bytes-memory-and-types/), we saw that memory is a row of numbered byte boxes. A **variable** is simply a human-friendly name attached to one of those boxes so you do not have to remember raw memory addresses.

## `let`, `mut`, and `const`

Tinoc gives you three keywords to declare named values:

```tinoc
let name: Type = expr;    // immutable: value cannot be reassigned
mut name: Type = expr;    // mutable: value can be reassigned
const NAME: Type = expr;  // compile-time constant: fixed before program runs
```

**Listing 3.1: `let`, `mut`, and `const` (`code/ch03/01_let_mut_const.tnc`)**

```tinoc
import std.io;

const MAX_SCORE: i32 = 100;

proc main(): i32 {
    let player: str = "Sam";
    mut score = 40; // Type inferred as i32

    score += 15;
    io.printlnf("player={}, score={}/{}", player, score, MAX_SCORE);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch03/01_let_mut_const.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.42 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.55 ms
player=Sam, score=55/100
```

Notice two helpful details:

- **Type inference:** In `mut score = 40;`, we left out `: i32`. Tinoc figured out the type from `40`. You can always write the type explicitly when you want a specific width like `u8` or `i64`.
- **Naming style:** Regular variables use `snake_case` (`player`, `max_hits`), while top-level `const` values usually use `SCREAMING_SNAKE_CASE` (`MAX_SCORE`).

## Broken Code Before the Fix: Mutating a `let`

If you try to change a `let` variable, Tinoc stops you at compile time. Open `code/ch03/fail_01_mutate_let.tnc`:

```tinoc
import std.io;

proc main(): i32 {
    let lives: i32 = 3;
    lives = 2; // Compile error: cannot reassign a 'let' variable
    io.println(lives);
    return 0;
}
```

Running `tinoc check code/ch03/fail_01_mutate_let.tnc` prints:

```text
error[SEMA]: cannot assign to immutable variable 'lives'
  ╭─[ code/ch03/fail_01_mutate_let.tnc:5:5 ]
  │
3 │ proc main(): i32 {
4 │     let lives: i32 = 3;
  │     ──────┬───────
  │           ╰── declared with 'let' here
5 │     lives = 2; // Compile error: cannot reassign a 'let' variable
  │     ^^^^^ cannot reassign immutable binding
6 │     io.println(lives);
  │
  ╰─ help:     declare with 'mut' instead of 'let' to allow reassignment
```

This is a feature, not a nuisance. When you read someone else's code and see `let`, you immediately know that value will never change later in the block.

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Always start with `let`. Only switch to `mut` when you truly need to reassign the variable.

</div>
</aside>

## Converting Types Explicitly: `@cast` and `@bit_cast`

In some languages, mixing an `i32` and an `f64` converts one of them silently. Tinoc refuses to guess when a conversion might lose data or change meaning. Instead, you ask for conversions explicitly:

- **`@cast(TargetType, value)`** converts a value from one type to another (for example, turning `i32` `7` into `f64` `7.0`, or dropping decimals from `19.95` to `19`).
- **`@bit_cast(TargetType, value)`** keeps the **exact same raw bits** and reinterprets them as another type of the **same byte size** (for example, inspecting the IEEE 754 bits of an `f32` as a `u32`).

**Listing 3.2: `@cast` and `@bit_cast` (`code/ch03/02_casts_and_bit_cast.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    // Widening cast (safe, no data lost)
    let small: i16 = 300;
    let wide: i64 = @cast(i64, small);

    // Integer to float for exact division
    let hits: i32 = 7;
    let tries: i32 = 2;
    let avg: f64 = @cast(f64, hits) / @cast(f64, tries);

    // Narrowing float to integer (drops fractional part)
    let price: f64 = 19.95;
    let whole: i32 = @cast(i32, price);

    // Reinterpreting raw IEEE 754 bits of 1.0f32 as u32
    let f: f32 = 1.0;
    let bits: u32 = @bit_cast(u32, f);

    io.printlnf("wide={}, avg={}, whole={}, 1.0f32 bits={}",
        wide, avg, whole, bits);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch03/02_casts_and_bit_cast.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.51 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.55 ms
wide=300, avg=3.5, whole=19, 1.0f32 bits=1065353216
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

`@cast(i32, 19.95)` does **not** round to `20`—it truncates toward zero and gives `19`. Narrowing a big integer like `@cast(u8, 300)` keeps only the bottom 8 bits (`44`). Always check bounds before narrowing!

</div>
</aside>

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

You will also see `const` used for compile-time generics and concepts later in [Chapter 21](/chapters/21-generic-procedures-and-types/), and variable scope rules in [Chapter 8](/chapters/08-procedures-and-scope/).

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `code/ch03/01_let_mut_const.tnc` and `code/ch03/02_casts_and_bit_cast.tnc`.
2. Run `tinoc check code/ch03/fail_01_mutate_let.tnc`, then fix it in a copy so it compiles and prints `2`.
3. Explain in one sentence the difference between `let` and `const`.

**Practice**

4. Declare a `const TAX_RATE: f64 = 0.18;`, a `let subtotal: f64 = 250.0;`, and print the tax and grand total.
5. Declare `mut hp: i32 = 100;`, subtract `35`, add `10`, and print `hp` after each step.
6. Cast `i32` `5` and `i32` `4` to `f64` and print `5 / 4` as a decimal (`1.25`).

**Build It**

7. Write a Celsius-to-Fahrenheit converter using `const` for `9.0`, `5.0`, and `32.0`. Test it with `0.0`, `25.0`, and `100.0`.
8. Write a program that converts a total number of seconds (`let total_sec: i32 = 3665;`) into hours, minutes, and remaining seconds.
9. Test narrowing `@cast(u8, 256)` and `@cast(u8, 257)` and explain why you get `0` and `1`.

**Challenge**

10. Use `@bit_cast(u32, @cast(f32, -1.0))` and compare its value with `@bit_cast(u32, @cast(f32, 1.0))`. Why do they differ by `2147483648` (`0x8000_0000`)?
11. Try `@bit_cast(u64, @cast(f32, 1.0))` and read the compiler error explaining why sizes must match.
12. Try using a `mut` variable inside a `const` expression (`const BAD: i32 = score;`) and read the compiler diagnostic.

</div>
</aside>
{% endraw %}
