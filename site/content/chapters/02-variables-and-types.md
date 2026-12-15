+++
title = "2. Variables, Constants, and Types"
description = "Declare immutable and mutable bindings, use fixed-width numbers, and cast safely."
weight = 2

[extra]
part = 1
part_label = "Part I · Getting Started & First Programs"
short_label = "2. Variables, Constants, and Types"
+++
{% raw %}
# Chapter 2: Variables, Constants, and Types

In Tinoc, you decide up front whether a value can change. Every number type also has an exact bit size, so your code behaves the same way across machines.

## `let`, `mut`, and `const`

Tinoc gives you three ways to name a value:

```tinoc
let name: Type = expr;    // immutable variable (cannot be reassigned)
mut name: Type = expr;    // mutable variable (can be reassigned)
const NAME: Type = expr;  // compile-time constant
```

**Listing 2.1: Variables and Constants (`code/ch02/01_let_mut_const.tnc`)**

```tinoc
import std.io;

const MAX_PLAYERS: i32 = 4;

proc main(): i32 {
    let name: str = "Ari";
    mut score: i32 = 10;

    score += 25;

    io.printlnf("player={}, score={}, max={}", name, score, MAX_PLAYERS);
    return 0;
}
```

Expected output:

```text
player=Ari, score=35, max=4
```

You can omit the type when Tinoc can infer it from the right-hand side (for example, `let ok = true;`), but writing the type explicitly makes numbers clearer when size matters.

### What Happens When You Mutate a `let`?

Let's break it on purpose so you can see the compiler error (`code/ch02/fail_01_mutate_let.tnc`):

```tinoc
import std.io;

proc main(): i32 {
    let lives: i32 = 3;
    lives = 2; // Compile error!
    io.println(lives);
    return 0;
}
```

When you run `tinoc check code/ch02/fail_01_mutate_let.tnc`, Tinoc stops the build and tells you how to fix it:

```text
error[SEMA]: cannot assign to immutable variable 'lives'
  ╰─ help: declare with 'mut' instead of 'let' to allow reassignment
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Default to `let` for almost everything. Only switch to `mut` when a variable actually needs to change. It makes bugs much easier to spot.

</div>
</aside>

## Primitive Types

Think of computer memory as one giant array of bytes. Every type tells the compiler how many bytes a value takes and how to read those bytes.

| Type | Size | What it stores |
| :--- | :--- | :--- |
| `i8`, `i16`, `i32`, `i64` | 1, 2, 4, 8 bytes | Signed integers (negative and positive) |
| `u8`, `u16`, `u32`, `u64` | 1, 2, 4, 8 bytes | Unsigned integers (zero and positive) |
| `isize`, `usize` | Pointer width | Signed/unsigned size for indexes and lengths |
| `f32`, `f64` | 4, 8 bytes | Floating-point numbers (IEEE 754) |
| `bool` | 1 byte | `true` or `false` |
| `char` | 1 byte | Single ASCII/byte character literal (`'A'`) |
| `str` | Pointer + `usize` | Immutable UTF-8 text view (`ptr` + `len`) |
| `void` | 0 bytes | No value (for procedures that return nothing) |

## Literals and Digit Separators

Tinoc supports decimal, hex (`0x`), binary (`0b`), and octal (`0o`) integers, and you can use `_` inside numbers to make them easier to read.

**Listing 2.2: Primitives and Literals (`code/ch02/02_primitives_and_literals.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    let dec: i32 = 1_000_000;
    let hex: u32 = 0xFF_00;
    let bin: u8 = 0b1010_0101;
    let oct: u16 = 0o755;

    let pi: f64 = 3.14159;
    let ok: bool = true;
    let letter: char = 'T';
    let lang: str = "Tinoc";

    io.printlnf("dec={}, hex={}, bin={}, oct={}", dec, hex, bin, oct);
    io.printlnf("pi={}, ok={}, letter={}, lang={}", pi, ok, letter, lang);
    return 0;
}
```

Expected output:

```text
dec=1000000, hex=65280, bin=165, oct=493
pi=3.14159, ok=true, letter=T, lang=Tinoc
```

## Sizes, Alignment, and Explicit Casts

Tinoc does not silently convert between different numeric types when it could lose data. Instead, you use `@cast(TargetType, expr)` for value conversion and `@bit_cast(TargetType, expr)` when you want to reinterpret the raw bits of two same-sized types.

**Listing 2.3: `@size_of`, `@align_of`, `@cast`, and `@bit_cast` (`code/ch02/03_sizes_and_casts.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    io.printlnf("i8={} B, i32={} B, i64={} B, f64={} B",
        @size_of(i8), @size_of(i32), @size_of(i64), @size_of(f64));
    io.printlnf("align of i64 = {} B", @align_of(i64));

    let count: i32 = 7;
    let ratio: f64 = @cast(f64, count) / 2.0;
    let bits: u32 = @bit_cast(u32, @cast(f32, 1.0));

    io.printlnf("ratio={}, 1.0f32 bits={}", ratio, bits);
    return 0;
}
```

Expected output:

```text
i8=1 B, i32=4 B, i64=8 B, f64=8 B
align of i64 = 8 B
ratio=3.5, 1.0f32 bits=1065353216
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

`@cast(i32, 3.9)` drops the decimal part and gives `3`, and casting a large `i64` into a `u8` keeps only the low 8 bits. Always check ranges before narrowing a number.

</div>
</aside>

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

1. Fix `code/ch02/fail_01_mutate_let.tnc` so it compiles and prints `2`.
2. Print `@size_of(usize)`, `@size_of(str)`, and `@size_of(bool)` on your machine.
3. Write a small program that converts a Celsius temperature (`f64`) to Fahrenheit using `(c * 9.0 / 5.0) + 32.0`.
4. Try `@bit_cast(u32, @cast(f32, -1.0))` and see how the sign bit changes the result.

</div>
</aside>
{% endraw %}
