+++
title = "7. Repeating Work: while, loop, and for"
description = "Repeat tasks cleanly with while, infinite loop, break, continue, and all three for forms."
weight = 7

[extra]
part = 2
part_label = "Part II · Control Flow & Procedures"
short_label = "7. Repeating Work: while, loop, and for"
+++
{% raw %}
# Chapter 7: Repeating Work: `while`, `loop`, and `for`

Computers are great at repeating the same task thousands of times without getting tired. Tinoc gives you three loop keywords: **`while`**, **`loop`**, and **`for`**.

## `while` and `loop`

- **`while condition { ... }`** checks the condition *before* each pass and keeps running while it is `true`.
- **`loop { ... }`** runs forever until your code exits with `break;` or `return`.

Inside any loop, you also have two jump statements:

- **`continue;`** skips the rest of the current pass and jumps straight to the next pass.
- **`break;`** exits the loop immediately.

**Listing 7.1: `while` and `loop` (`code/ch07/01_while_and_loop.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    // 1. while loop
    mut count: i32 = 3;
    while count > 0 {
        io.print(count, " ");
        count -= 1;
    }
    io.println("lift off!");

    // 2. loop with continue and break
    mut n: i32 = 0;
    loop {
        n += 1;
        if n == 3 {
            continue; // skip 3
        }
        io.print(n, " ");
        if n >= 5 {
            break; // stop the loop
        }
    }
    io.newline();
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch07/01_while_and_loop.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.40 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.50 ms
3 2 1 lift off!
1 2 4 5 
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

In a `while` loop, make sure something inside the loop moves the condition toward `false`. If you forget `count -= 1;`, the loop will run forever (press `Ctrl+C` in your terminal to stop an infinite loop).

</div>
</aside>

## All Three `for` Loop Forms (and the `->` Capture)

Tinoc's `for` keyword covers three common patterns:

1. **Range `for`:**
   - `for lo..hi -> i { ... }` counts from `lo` up to `hi - 1` (**exclusive**).
   - `for lo..=hi -> i { ... }` counts from `lo` up to `hi` (**inclusive**).
2. **For-each `for`:**
   - `for items -> item { ... }` visits every element of an array ([Chapter 11](/chapters/11-fixed-arrays/)) or slice ([Chapter 12](/chapters/12-slices-and-std-slice/)).
3. **C-style `for`:**
   - `for mut i = 0; i < n; i += 2 { ... }` gives you full control when you want a custom step like counting backward or skipping by 2.

### What Does `-> name` Mean?

The arrow **`->`** is Tinoc's **capture** syntax. In `for 0..4 -> i`, the loop produces each number (`0`, `1`, `2`, `3`) and **captures** the current value into a loop variable named `i` (which only lives inside the loop body). In `for prices -> p`, each element of `prices` is captured into `p`.

You will see this same `->` capture arrow again later in the book:

- Capturing an error value in `catch -> e` ([Chapter 19](/chapters/19-error-unions-try-and-catch/)).
- Capturing an error on cleanup in `errdefer -> e` ([Chapter 20](/chapters/20-cleanup-defer-and-errdefer/)).
- Capturing compile-time fields or arguments in `when for` ([Chapter 22](/chapters/22-comptime-variadics-reflection/)).

**Listing 7.2: Range, For-Each, and C-Style `for` (`code/ch07/02_for_loops.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    // 1. Exclusive range (0, 1, 2, 3)
    io.print("0..4:  ");
    for 0..4 -> i {
        io.print(i, " ");
    }
    io.newline();

    // 2. Inclusive range (1, 2, 3, 4, 5)
    mut sum: i32 = 0;
    for 1..=5 -> i {
        sum += i;
    }
    io.printlnf("sum 1..=5 = {}", sum);

    // 3. For-each over an array
    let prices: [4]i32 = [10, 25, 15, 50];
    mut total: i32 = 0;
    for prices -> p {
        total += p;
    }
    io.printlnf("total = {}", total);

    // 4. C-style for loop with custom step (-2)
    io.print("step -2: ");
    for mut k: i32 = 8; k > 0; k -= 2 {
        io.print(k, " ");
    }
    io.newline();
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch07/02_for_loops.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.45 ms  lex · parse · sema · codegen
  ├─ cc       2.20 ms  <jit>
  ╰─ ok      11.65 ms
0..4:  0 1 2 3 
sum 1..=5 = 15
total = 100
step -2: 8 6 4 2 
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Use `for 0..n -> i` and `for items -> x` as your everyday defaults. They are short, easy to read, and prevent off-by-one bugs. Save C-style `for` for custom steps or backward loops.

</div>
</aside>

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

In a C-style `for`, any of the three parts (init, condition, step) can be left empty—for example `for ; i < 10; i += 1 { ... }`. Notice also that Tinoc does not have labeled `break`/`continue`; for exiting deeply nested loops cleanly, put the loops inside a helper procedure ([Chapter 8](/chapters/08-procedures-and-scope/)) and `return`.

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `code/ch07/01_while_and_loop.tnc` and `code/ch07/02_for_loops.tnc`.
2. Print all numbers from `1` to `10` using `for 1..=10 -> i`.
3. Print all numbers from `10` down to `1` using a `while` loop.

**Practice**

4. Compute the sum of all even numbers from `1` to `100`.
5. Write classic **FizzBuzz** for `1..=30`: print `"FizzBuzz"` if divisible by 15, `"Fizz"` if by 3, `"Buzz"` if by 5, otherwise print the number.
6. Print the multiplication table for `7` (`7 x 1 = 7` up to `7 x 10 = 70`).
7. Loop over `let nums: [5]i32 = [12, 4, 27, 9, 18];` with `for nums -> n` and find the largest value.

**Build It**

8. Print a right-angled triangle of `*` characters with 5 rows using nested `for` loops.
9. Write a program that counts how many digits are in `let num: i32 = 98765;` by dividing by `10` in a `while` loop.
10. Use `loop` with `break` to find the first number greater than `100` that is divisible by both `7` and `11`.

**Challenge**

11. Print the first 15 Fibonacci numbers (`0, 1, 1, 2, 3, 5, 8, ...`).
12. Write a loop that checks whether `let n: i32 = 97;` is a prime number and prints `true` or `false`.
13. Print a 5×5 multiplication grid with neat spacing using nested `for 1..=5` loops.

</div>
</aside>
{% endraw %}
