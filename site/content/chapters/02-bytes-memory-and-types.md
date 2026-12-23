+++
title = "2. Bytes, Memory, and Primitive Types"
description = "Understand how computers store data in memory and learn every primitive type in Tinoc."
weight = 2

[extra]
part = 1
part_label = "Part I · Getting Started & First Programs"
short_label = "2. Bytes, Memory, and Primitive Types"
+++
{% raw %}
# Chapter 2: Bytes, Memory, and Primitive Types

Before we store values in variables ([Chapter 3](/chapters/03-variables-constants-and-casting/)), it helps to know *how* a computer actually holds data. Once you have this simple picture in your head, pointers, arrays, and memory in later chapters will make instant sense.

## Memory Is One Big Row of Byte Boxes

Think of your computer's RAM (memory) as a giant hallway lined with millions of tiny numbered mailboxes:

```text
Address:   0      1      2      3      4      5      6      7
        +------+------+------+------+------+------+------+------+
Value:  | 0x48 | 0x69 | 0x00 | 0x2A | 0x00 | 0x00 | 0x00 | 0x01 |
        +------+------+------+------+------+------+------+------+
```

- Each mailbox holds **1 byte** (8 **bits**, where each bit is either `0` or `1`).
- One byte can hold `256` different patterns (numbers `0` to `255`).
- Larger numbers simply use **2, 4, or 8 neighboring mailboxes** together.
- Every mailbox has a number called its **address** (we will use addresses directly in [Chapter 16](/chapters/16-references-and-raw-pointers/)).

A **type** tells the Tinoc compiler two things: how many bytes a value uses, and how to read the bits inside those bytes.

## Tinoc's Primitive Types

Tinoc uses **fixed-width** number types, so an `i32` is *always* 32 bits (4 bytes) on Linux, macOS, Windows, and Termux.

| Type | Size | Range / Meaning |
| :--- | :--- | :--- |
| `i8` | 1 byte | Signed integer: `-128` to `127` |
| `i16` | 2 bytes | Signed integer: `-32,768` to `32,767` |
| `i32` | 4 bytes | Signed integer: about `-2.1` billion to `+2.1` billion |
| `i64` | 8 bytes | Signed integer: about `-9.2e18` to `+9.2e18` |
| `isize` | 4 or 8 bytes | Signed integer matching CPU pointer size |
| `u8` | 1 byte | Unsigned integer: `0` to `255` (a single byte) |
| `u16` | 2 bytes | Unsigned integer: `0` to `65,535` |
| `u32` | 4 bytes | Unsigned integer: `0` to `4,294,967,295` |
| `u64` | 8 bytes | Unsigned integer: `0` to `18,446,744,073,709,551,615` |
| `usize` | 4 or 8 bytes | Unsigned size for lengths and array indexes |
| `f32` | 4 bytes | Single-precision decimal number (IEEE 754) |
| `f64` | 8 bytes | Double-precision decimal number (default choice for decimals) |
| `bool` | 1 byte | `true` or `false` |
| `char` | 1 byte | An unsigned ASCII/byte character (`0` to `255`, like `'A'` or `'\n'`); comparing it directly with signed `i32` or `c_int` is a compile error — cast explicitly with `@cast` |
| `str` | 2 × `usize` | Immutable UTF-8 text view (`ptr` + `len`) — see [Chapter 13](/chapters/13-strings-bytes-and-utf8/) |
| `void` | 0 bytes | Means "no value" (used for procedures that return nothing) |

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

**Signed vs. Unsigned:** Types starting with `i` (**i**nteger) can hold negative numbers, zero, and positive numbers. Types starting with `u` (**u**nsigned) can only hold zero and positive numbers, so they give you twice the positive range for the same number of bytes.

</div>
</aside>

## Number Bases and Literals

Humans count in base 10 (**decimal**), but computers count in base 2 (**binary**). Because long binary numbers are hard to read, programmers also use base 16 (**hexadecimal**, `0x`) and base 8 (**octal**, `0o`).

Tinoc lets you write numbers in all four bases and add `_` separators anywhere between digits to keep big numbers readable:

- Decimal: `1_000_000`
- Hexadecimal (`0x` or `0X`): `0xFF_88_00` (each hex digit is 4 bits, so 2 hex digits = 1 byte)
- Binary (`0b` or `0B`): `0b1010_0101`
- Octal (`0o` or `0O`): `0o755` (often used for file permissions)

**Listing 2.1: Primitive Types and Literals (`code/ch02/01_types_and_literals.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    let players: i32 = 42;
    let balance: i64 = -1_500_000;
    let byte_val: u8 = 255;

    let hex_color: u32 = 0xFF_88_00;
    let flags: u8 = 0b1010_0101;
    let perms: u16 = 0o755;

    let pi: f64 = 3.14159;
    let speed: f32 = 12.5;
    let is_ready: bool = true;
    let grade: char = 'A';
    let title: str = "Tinoc";

    io.printlnf("players={}, balance={}, byte_val={}", players, balance, byte_val);
    io.printlnf("hex={}, bin={}, oct={}", hex_color, flags, perms);
    io.printlnf("pi={}, speed={}, ready={}, grade={}, title={}",
        pi, speed, is_ready, grade, title);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch02/01_types_and_literals.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.55 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.55 ms
players=42, balance=-1500000, byte_val=255
hex=16746496, bin=165, oct=493
pi=3.14159, speed=12.5, ready=true, grade=A, title=Tinoc
```

We used `let` here to name our values. We will cover `let`, `mut`, and `const` in detail in [Chapter 3](/chapters/03-variables-constants-and-casting/).

## Checking Real Sizes in Memory

You never have to guess how many bytes a type takes. Tinoc gives you two compile-time builtins:

- `@size_of(Type)` returns the size in bytes as a `usize`.
- `@align_of(Type)` returns the memory alignment in bytes (we will revisit alignment with structs in [Chapter 14](/chapters/14-structs-and-data-layout/)).

**Listing 2.2: Checking Byte Sizes (`code/ch02/02_sizes_in_memory.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    io.printlnf("bool  : {} byte", @size_of(bool));
    io.printlnf("char  : {} byte", @size_of(char));
    io.printlnf("i8/u8 : {} / {} byte", @size_of(i8), @size_of(u8));
    io.printlnf("i16   : {} bytes", @size_of(i16));
    io.printlnf("i32   : {} bytes", @size_of(i32));
    io.printlnf("i64   : {} bytes (align {})", @size_of(i64), @align_of(i64));
    io.printlnf("usize : {} bytes", @size_of(usize));
    io.printlnf("f32   : {} bytes", @size_of(f32));
    io.printlnf("f64   : {} bytes", @size_of(f64));
    io.printlnf("str   : {} bytes", @size_of(str));
    return 0;
}
```

Exact terminal output on a 64-bit CPU:

```text
tinoc[RUN]: code/ch02/02_sizes_in_memory.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.40 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.55 ms
bool  : 1 byte
char  : 1 byte
i8/u8 : 1 / 1 byte
i16   : 2 bytes
i32   : 4 bytes
i64   : 8 bytes (align 8)
usize : 8 bytes
f32   : 4 bytes
f64   : 8 bytes
str   : 16 bytes
```

Notice `str` is `16` bytes on a 64-bit machine because it stores two 8-byte values: a pointer to the first byte and a `usize` length.

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

When you are not sure which number type to pick, use **`i32`** (or `i64`) for whole numbers, **`usize`** for counts and array indexes, and **`f64`** for decimals.

</div>
</aside>

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

`f32` and `f64` store decimals in binary, so some base-10 fractions like `0.1 + 0.2` are tiny approximations (not exact `0.3`). Never store money as floats—store cents as `i64` instead!

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `code/ch02/01_types_and_literals.tnc` and `code/ch02/02_sizes_in_memory.tnc`.
2. In your head, convert `0b0000_1111` and `0x10` to decimal, then print them in Tinoc to check your answer.
3. What is the difference between `i8` and `u8`? Write down the smallest and largest number each can hold.

**Practice**

4. Write a program that stores your age (`u8`), the current year (`u16`), and the population of Earth (`u64`) using `_` digit separators, then prints them.
5. Print `@size_of` and `@align_of` for `u16`, `u32`, `u64`, and `isize`.
6. Store the RGB color `#1E90FF` as a `u32` hex literal (`0x1E_90_FF`) and print it.

**Build It**

7. Write a program that declares one variable for every single primitive type in the table above (except `void`) and prints them.
8. Try storing `300` inside a `u8` (`let x: u8 = 300;`) and see what `tinoc check` tells you.
9. Write a program that stores a product price in cents (`i64`, e.g., `1999` for `$19.99`) and prints dollars and cents using `/` and `%` (covered next in [Chapter 4](/chapters/04-operators-and-expressions/)).

**Challenge**

10. Why does `str` take `16` bytes on 64-bit CPUs whether the text is `"Hi"` or a 1,000-word essay? Explain in 2 sentences.
11. Test `0.1 + 0.2 == 0.3` with `f64` in Tinoc and print the result.
12. Check `std.math` constants (`I8_MIN`, `I8_MAX`, `U64_MAX`) by importing `std.math` and printing them.

</div>
</aside>
{% endraw %}
