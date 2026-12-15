+++
title = "4. Operators and Expressions"
description = "Master math, comparisons, logical and/or/!, bitwise operators, and Tinoc's precedence table."
weight = 4

[extra]
part = 1
part_label = "Part I · Getting Started & First Programs"
short_label = "4. Operators and Expressions"
+++
{% raw %}
# Chapter 4: Operators and Expressions

An **expression** computes a value (like `2 + 3` or `age >= 18`). An **operator** is the symbol or word that tells Tinoc which calculation to perform.

## Arithmetic and Comparisons

Tinoc supports the standard math operators: `+`, `-`, `*`, `/`, and `%` (remainder).

One thing trips up almost every beginner at first: **integer division drops the remainder**. So `10 / 3` is `3` (not `3.33333`), and `10 % 3` gives you the leftover `1`. If you want decimals, cast to `f64` first ([Chapter 3](/chapters/03-variables-constants-and-casting/)).

**Listing 4.1: Math and Comparisons (`code/ch04/01_math_and_compare.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    let a: i32 = 10;
    let b: i32 = 3;

    io.printlnf("add = {}", a + b);
    io.printlnf("sub = {}", a - b);
    io.printlnf("mul = {}", a * b);
    io.printlnf("int div = {}", a / b);
    io.printlnf("rem = {}", a % b);
    io.printlnf("float div = {}", @cast(f64, a) / @cast(f64, b));

    io.printlnf("a > b  : {}", a > b);
    io.printlnf("a == b : {}", a == b);
    io.printlnf("a != b : {}", a != b);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch04/01_math_and_compare.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.45 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.55 ms
add = 13
sub = 7
mul = 30
int div = 3
rem = 1
float div = 3.33333
a > b  : true
a == b : false
a != b : true
```

Comparison operators (`==`, `!=`, `<`, `<=`, `>`, `>=`) always produce a `bool` (`true` or `false`), which you will use in `if` statements in [Chapter 6](/chapters/06-decisions-if-and-switch/).

## Logical Operators (`and`, `or`, `!`)

Unlike C, Tinoc uses the plain English words **`and`** and **`or`** for boolean logic, and `!` for "not":

| Expression | Result |
| :--- | :--- |
| `true and true` | `true` (all other `and` pairs are `false`) |
| `false or false` | `false` (all other `or` pairs are `true`) |
| `!true` / `!false` | `false` / `true` |

Both `and` and `or` **short-circuit**: in `a and b`, if `a` is already `false`, Tinoc does not even evaluate `b`.

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

**Coming from C, Java, or JS?** If you accidentally type `&&` or `||`, Tinoc catches it and reminds you to write `and` or `or` instead.

</div>
</aside>

## Bitwise Operators, Compound Assignment, and `++`

Bitwise operators work on each individual bit (`0` or `1`) of an integer:

- `&` (AND): `1` only if both bits are `1` (`0b0101 & 0b0011 == 0b0001`).
- `|` (OR): `1` if either bit is `1` (`0b0101 | 0b0011 == 0b0111`).
- `^` (XOR): `1` if the bits are different (`0b0101 ^ 0b0011 == 0b0110`).
- `~` (NOT): flips every bit.
- `<<` and `>>` (shifts): slide bits left (multiplying by powers of 2) or right (dividing by powers of 2).

Compound assignments (`+=`, `-=`, `*=`, `/=`, `%=`, `<<=`, `>>=`, `&=`, `^=`, `|=`) update a `mut` variable in place, and `++` joins two **compile-time** string literals.

**Listing 4.2: Logic, Bitwise, and `++` (`code/ch04/02_logic_and_bitwise.tnc`)**

```tinoc
import std.io;

const BANNER: str = "Tinoc " ++ "Operators";

proc main(): i32 {
    let age: i32 = 20;
    let has_ticket: bool = true;

    let can_enter = (age >= 18) and has_ticket;
    let needs_help = (age < 12) or !has_ticket;
    io.printlnf("can_enter={}, needs_help={}", can_enter, needs_help);

    mut mask: u8 = 0b0101;
    let other: u8 = 0b0011;
    io.printlnf("and={}, or={}, xor={}", mask & other, mask | other, mask ^ other);
    io.printlnf("shl={}, shr={}", mask << 1, mask >> 1);

    mask |= 0b1000;
    io.printlnf("after |= 0b1000: {}", mask);
    io.println(BANNER);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch04/02_logic_and_bitwise.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.40 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.55 ms
can_enter=true, needs_help=false
and=1, or=7, xor=6
shl=10, shr=2
after |= 0b1000: 13
Tinoc Operators
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

`++` only joins compile-time constant strings. For building strings dynamically at runtime, use `std.collections.string.String` ([Chapter 25](/chapters/25-standard-collections/)) or `std.fmt` ([Chapter 13](/chapters/13-strings-bytes-and-utf8/)).

</div>
</aside>

## Full Operator Precedence Table

When an expression has multiple operators, Tinoc evaluates higher-priority rows first (from **1 = highest** to **13 = lowest**). You can always add parentheses `(...)` to make your intent obvious.

| Priority | Operators | Category |
| :--- | :--- | :--- |
| 1 | `.*`, `.&`, `.field`, `()`, `[]`, `[a..b]` | Postfix (deref, field, call, index, slice) |
| 2 | `try`, `&`, `&mut`, `&raw`, `+`, `-`, `!`, `~` | Unary prefix |
| 3 | `*`, `/`, `%` | Multiplicative |
| 4 | `+`, `-`, `++` | Additive & compile-time string join |
| 5 | `<<`, `>>` | Bit shifts |
| 6 | `&` | Bitwise AND |
| 7 | `^` | Bitwise XOR |
| 8 | `\|` | Bitwise OR |
| 9 | `<`, `<=`, `>`, `>=` | Relational |
| 10 | `==`, `!=` | Equality |
| 11 | `and` | Logical AND |
| 12 | `or` | Logical OR |
| 13 | `catch` | Error fallback ([Chapter 19](/chapters/19-error-unions-try-and-catch/)) |

Assignment (`=`, `+=`, etc.) is a **statement**, not an expression. That means you can never accidentally write `if x = 5` when you meant `if x == 5`. See [Appendix A](/chapters/appendix-a-language-reference/) for the complete grammar reference.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `code/ch04/01_math_and_compare.tnc` and `code/ch04/02_logic_and_bitwise.tnc`.
2. Predict the output of `2 + 3 * 4` vs. `(2 + 3) * 4`, then check in Tinoc.
3. What is `17 / 5` and `17 % 5`? Verify with `io.printlnf`.

**Practice**

4. Write an expression that checks if a number `n` is even (`n % 2 == 0`) and test it on `4`, `7`, and `0`.
5. Check whether `x` is between `10` and `20` inclusive using `and`.
6. Check whether a year `y` is a leap year: `(y % 4 == 0 and y % 100 != 0) or (y % 400 == 0)`. Test `2000`, `1900`, `2024`, and `2026`.
7. Start with `mut flags: u8 = 0;` and set bit 0 and bit 3 using `|=` and `<<`. Print the final value (`9`).

**Build It**

8. Given `let flags: u8 = 0b1011;`, clear bit 1 using `&= ~(1 << 1)` and print the result (`0b1001`, which is `9`).
9. Toggle bit 2 of `mut flags: u8 = 0b0101;` twice using `^= (1 << 2)` and print after each toggle.
10. Build a constant greeting using `const` and `++` from three separate string literals.
11. Calculate the area and perimeter of a rectangle (`width: f64`, `height: f64`) and print both.

**Challenge**

12. Swap two `mut` integers `a` and `b` using XOR (`a ^= b; b ^= a; a ^= b;`) and verify they swapped.
13. Extract the red, green, and blue bytes from `let color: u32 = 0x1E_90_FF;` using `>>` and `& 0xFF`.
14. Check whether `n` is a power of two using `(n > 0) and ((n & (n - 1)) == 0)`. Test it on `1`, `2`, `6`, `8`, and `16`.

</div>
</aside>
{% endraw %}
