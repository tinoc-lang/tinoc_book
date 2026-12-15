+++
title = "6. Making Decisions: if, else, and switch"
description = "Branch your program using if/else chains and safe, non-fallthrough switch statements."
weight = 6

[extra]
part = 2
part_label = "Part II · Control Flow & Procedures"
short_label = "6. Making Decisions: if, else, and switch"
+++
{% raw %}
# Chapter 6: Making Decisions: `if`, `else`, and `switch`

Until now, every program we wrote ran straight from top to bottom. Real programs need to make choices—for example, checking if a user is logged in, if a temperature is too high, or which menu key was pressed.

## `if`, `else if`, and `else`

An `if` statement runs a block of code only when its condition is `true` (`bool` from [Chapter 4](/chapters/04-operators-and-expressions/)):

```tinoc
if condition {
    // runs when condition is true
} else if other_condition {
    // runs when the first was false and this one is true
} else {
    // runs when all checks above were false
}
```

In Tinoc, you do not need parentheses around the condition, and braces `{ ... }` are always required. This prevents the famous C bug where a single missing brace makes the wrong line run.

**Listing 6.1: Branching with `if` and `else` (`code/ch06/01_if_else.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    let temp: i32 = 24;
    let is_raining: bool = false;

    if temp >= 30 {
        io.println("Hot outside.");
    } else if temp >= 20 {
        io.println("Warm and comfortable.");
    } else {
        io.println("Cool outside.");
    }

    if (temp >= 20) and !is_raining {
        io.println("Great weather for a walk.");
    }
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch06/01_if_else.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.30 ms  lex · parse · sema · codegen
  ├─ cc       2.05 ms  <jit>
  ╰─ ok      11.35 ms
Warm and comfortable.
Great weather for a walk.
```

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

Tinoc only accepts a real `bool` in `if` conditions. Writing `if 1 { ... }` is a compile error, unlike C—use `if x != 0 { ... }` instead.

</div>
</aside>

## Multi-Way Decisions with `switch`

When you are comparing one value against many fixed choices, a long `if / else if` chain gets noisy. Tinoc gives you **`switch`**:

```tinoc
switch value {
    val1, val2 => single_stmt;
    val3 => {
        // multiple statements
    }
    else => fallback_stmt;
}
```

Here are the exact rules for `switch` in Tinoc:

- The `switch` value must be an **integer**, **`char`**, **`bool`**, or **`enum`** ([Chapter 15](/chapters/15-enums-unions-and-aliases/)). It does not match strings or floats—use `if / else if` for those.
- Each arm can match several comma-separated values (`1, 2, 3, 4, 5 =>`).
- **No fall-through:** Unlike C, Tinoc never falls from one arm into the next, so you do not write `break;` at the end of every arm.
- `else =>` is the catch-all arm and must come last.

**Listing 6.2: `switch` on Integers and Characters (`code/ch06/02_switch.tnc`)**

```tinoc
import std.io;

proc day_kind(day: i32): str {
    switch day {
        1, 2, 3, 4, 5 => return "weekday";
        6, 7 => return "weekend";
        else => return "invalid";
    }
}

proc main(): i32 {
    io.printlnf("day 2: {}", day_kind(2));
    io.printlnf("day 7: {}", day_kind(7));
    io.printlnf("day 9: {}", day_kind(9));

    let answer: char = 'Y';
    switch answer {
        'y', 'Y' => {
            io.println("Confirmed!");
        }
        'n', 'N' => {
            io.println("Cancelled.");
        }
        else => {
            io.println("Unknown choice.");
        }
    }
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch06/02_switch.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.45 ms  lex · parse · sema · codegen
  ├─ cc       2.15 ms  <jit>
  ╰─ ok      11.60 ms
day 2: weekday
day 7: weekend
day 9: invalid
Confirmed!
```

We used a helper procedure `day_kind` here; we will cover writing your own procedures in full in [Chapter 8](/chapters/08-procedures-and-scope/).

## Broken Code Before the Fix: Duplicate `switch` Cases

Tinoc checks your `switch` arms at compile time so you cannot accidentally handle the same value twice (`code/ch06/fail_01_duplicate_case.tnc`):

```tinoc
import std.io;

proc main(): i32 {
    let code: i32 = 1;
    switch code {
        1 => io.println("one");
        1 => io.println("duplicate!"); // Compile error: duplicate switch case
        else => io.println("other");
    }
    return 0;
}
```

Running `tinoc check code/ch06/fail_01_duplicate_case.tnc` prints:

```text
error[SEMA]: duplicate case value in 'switch'
  ╭─[ code/ch06/fail_01_duplicate_case.tnc:7:9 ]
  │
5 │     switch code {
6 │         1 => io.println("one");
  │         ┬
  │         ╰── first matched here
7 │         1 => io.println("duplicate!"); // Compile error: duplicate switch case
  │         ^ duplicate case value in 'switch'
8 │         else => io.println("other");
  ╰─
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

**Already know Rust?** If you accidentally type `match` instead of `switch`, Tinoc catches it and reminds you to use `switch`.

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `code/ch06/01_if_else.tnc` and `code/ch06/02_switch.tnc`.
2. Change `temp` in Listing 6.1 to `10` and `35` and check which branch runs each time.
3. Run `tinoc check code/ch06/fail_01_duplicate_case.tnc` and read the error message.

**Practice**

4. Write a program that checks an `i32` number `n` and prints `"positive"`, `"negative"`, or `"zero"`.
5. Write a `grade(score: i32): str` procedure using `if`/`else if`: `90+` is `"A"`, `80+` is `"B"`, `70+` is `"C"`, `60+` is `"D"`, else `"F"`.
6. Use `switch` on a month number (`1` to `12`) to return how many days it has (`31`, `30`, or `28`, and `0` for `else`).
7. Use `switch` on a `char` operator (`'+'`, `'-'`, `'*'`, `'/'`) to perform math on two `i32` numbers.

**Build It**

8. Write an HTTP status helper using `switch`: `200` -> `"OK"`, `201` -> `"Created"`, `400` -> `"Bad Request"`, `404` -> `"Not Found"`, `500` -> `"Server Error"`, `else` -> `"Other"`.
9. Write a ticket-price program: children under 12 pay `5`, seniors 65+ pay `7`, students (`is_student: bool`) pay `8`, everyone else pays `12`.
10. Combine `io.read_line()` ([Chapter 5](/chapters/05-comments-formatting-and-io/)) with `string.parse_i64` ([Chapter 13](/chapters/13-strings-bytes-and-utf8/)) and `if`/`else` to tell the user if the number they typed is even or odd.

**Challenge**

11. Try writing `switch` on a `str` variable and read the exact compiler error explaining which types `switch` supports.
12. Put an `else =>` arm *before* another case in a `switch` and check how Tinoc reports it.

</div>
</aside>
{% endraw %}
