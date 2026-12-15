+++
title = "3. Operators and Control Flow"
description = "Use Tinoc operators, if/else, switch, while, loop, and all three for loops."
weight = 3

[extra]
part = 1
part_label = "Part I · Getting Started & First Programs"
short_label = "3. Operators and Control Flow"
+++
{% raw %}
# Chapter 3: Operators and Control Flow

Tinoc keeps control flow small and readable. If you know C, Go, or Rust, almost everything will feel familiar, with two important differences: Tinoc writes `and`/`or` instead of `&&`/`||`, and uses `switch` instead of `match`.

## Operators

**Listing 3.1: Arithmetic, Logical, Bitwise, and `++` (`code/ch03/01_operators.tnc`)**

```tinoc
import std.io;

const GREETING: str = "Hello, " ++ "Tinoc!";

proc main(): i32 {
    let a: i32 = 10;
    let b: i32 = 3;
    io.printlnf("sum={}, div={}, rem={}", a + b, a / b, a % b);

    let ready = (a > 5) and (b != 0);
    let fallback = (a == 0) or !ready;
    io.printlnf("ready={}, fallback={}", ready, fallback);

    let flags: u8 = 0b0101;
    let mask: u8 = 0b0011;
    io.printlnf("and={}, or={}, xor={}, shl={}",
        flags & mask, flags | mask, flags ^ mask, flags << 1);

    io.println(GREETING);
    return 0;
}
```

Expected output:

```text
sum=13, div=3, rem=1
ready=true, fallback=false
and=1, or=7, xor=6, shl=10
Hello, Tinoc!
```

Here is the operator precedence order from **highest to lowest**:

| Level | Operators | Meaning |
| :--- | :--- | :--- |
| 1 | `.*`, `.&`, `.field`, `()`, `[]`, `[a..b]` | Deref, field, call, index, slice |
| 2 | `try`, `&`, `&mut`, `&raw`, `+`, `-`, `!`, `~` | Unary prefix ops |
| 3 | `*`, `/`, `%` | Multiply, divide, remainder |
| 4 | `+`, `-`, `++` | Add, subtract, compile-time string join |
| 5 | `<<`, `>>` | Bit shifts |
| 6 | `&`, `^`, `|` | Bitwise AND, XOR, OR (in that order) |
| 7 | `<`, `<=`, `>`, `>=`, `==`, `!=` | Comparisons |
| 8 | `and`, `or` | Logical AND, then logical OR |
| 9 | `catch` | Error fallback |

Assignment (`=`, `+=`, `-=`, `*=`, `/=`, `%=`, `<<=`, `>>=`, `&=`, `^=`, `|=`) is a statement, not an expression, so you cannot accidentally write `if (x = 5)`.

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

`++` only joins compile-time constant strings. To build strings at runtime, use `std.collections.string.String` or `std.fmt` (covered in Part III).

</div>
</aside>

## Branching: `if` and `switch`

`if` does not need parentheses around the condition, and always uses braces `{ ... }`. `switch` matches one or more comma-separated values per arm with `=>`, and does **not** fall through like C's `switch`.

```tinoc
switch value {
    1, 2 => stmt_or_block
    3 => { ... }
    else => stmt_or_block
}
```

**Listing 3.2: `if`/`else` and `switch` (`code/ch03/02_if_and_switch.tnc`)**

```tinoc
import std.io;

proc day_type(day: i32): str {
    switch day {
        1, 2, 3, 4, 5 => return "weekday";
        6, 7 => return "weekend";
        else => return "invalid";
    }
}

proc main(): i32 {
    let temp: i32 = 28;
    if temp >= 30 {
        io.println("hot");
    } else if temp >= 20 {
        io.println("warm");
    } else {
        io.println("cool");
    }

    io.printlnf("day 3: {}", day_type(3));
    io.printlnf("day 6: {}", day_type(6));
    io.printlnf("day 9: {}", day_type(9));
    return 0;
}
```

Expected output:

```text
warm
day 3: weekday
day 6: weekend
day 9: invalid
```

## Loops: `while`, `loop`, and `for`

Tinoc has three loop keywords:

- `while cond { ... }` repeats while `cond` is `true`.
- `loop { ... }` repeats forever until you hit `break` or `return`.
- `for` comes in three forms:
  1. **Range:** `for 0..5 -> i` (0 to 4) or `for 1..=5 -> i` (1 to 5).
  2. **For-each:** `for arr -> item` walks every element of an array or slice.
  3. **C-style:** `for mut i = 0; i < 5; i += 1 { ... }` when you need a custom step.

**Listing 3.3: All Main Loop Forms (`code/ch03/03_loops.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    // 1. while loop
    mut n: i32 = 3;
    while n > 0 {
        io.print(n, " ");
        n -= 1;
    }
    io.println("go!");

    // 2. loop with break and continue
    mut k: i32 = 0;
    loop {
        k += 1;
        if k == 2 {
            continue;
        }
        io.print(k, " ");
        if k >= 4 {
            break;
        }
    }
    io.newline();

    // 3. Range for (exclusive .. and inclusive ..=)
    mut sum: i32 = 0;
    for 1..=5 -> i {
        sum += i;
    }
    io.printlnf("sum 1..=5 = {}", sum);

    // 4. For-each over an array
    let scores: [3]i32 = [10, 20, 30];
    mut total: i32 = 0;
    for scores -> s {
        total += s;
    }
    io.printlnf("total = {}", total);
    return 0;
}
```

Expected output:

```text
3 2 1 go!
1 3 4 
sum 1..=5 = 15
total = 60
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Prefer `for 0..n -> i` and `for items -> item` over C-style `for` loops. They are shorter and avoid off-by-one mistakes.

</div>
</aside>

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

1. Write a FizzBuzz program for `1..=20` using `for 1..=20 -> n` and `if`/`else`.
2. Write a `grade(score: i32): str` procedure using `if`/`else if` that returns `"A"`, `"B"`, `"C"`, or `"F"`.
3. Use `switch` to map HTTP status codes (`200`, `201`, `404`, `500`, `else`) to short text labels.
4. Use bitwise `&` and `<<` to check whether bit 2 (`1 << 2`) is set in `0b1101`.

</div>
</aside>
{% endraw %}
