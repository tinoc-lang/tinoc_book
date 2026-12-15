+++
title = "8. Procedures and Scope"
description = "Organize code into reusable proc blocks, understand variable scope and shadowing, and write recursive procedures."
weight = 8

[extra]
part = 2
part_label = "Part II · Control Flow & Procedures"
short_label = "8. Procedures and Scope"
+++
{% raw %}
# Chapter 8: Procedures and Scope

Putting all your code inside `main` works for 20 lines, but quickly turns messy once a program grows. In Tinoc, you split work into small, reusable **procedures** using the `proc` keyword.

## Declaring and Calling Procedures

```tinoc
proc name(param1: Type1, param2: Type2): ReturnType {
    // body
    return value;
}
```

Key rules to know:

- Every parameter must have an explicit type (`w: i32, h: i32`).
- If a procedure returns nothing, you can write `: void` or leave off the return type (`proc greet(name: str) { ... }`).
- **No C header prototypes needed:** A procedure can call another procedure declared *later* in the same file.
- You can `return` early from anywhere inside the procedure (for example, to handle an edge case right at the top).

**Listing 8.1: Procedures and Early Returns (`code/ch08/01_procs_and_return.tnc`)**

```tinoc
import std.io;

// Procedures can call other procedures declared later in the file.
proc main(): i32 {
    greet("Maya");
    let area = rect_area(8, 5);
    io.printlnf("area = {}", area);
    io.printlnf("abs(-12) = {}", abs_val(-12));
    return 0;
}

proc greet(name: str) {
    io.printlnf("Hello, {}!", name);
}

proc rect_area(w: i32, h: i32): i32 {
    return w * h;
}

proc abs_val(n: i32): i32 {
    if n < 0 {
        return -n; // early return
    }
    return n;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch08/01_procs_and_return.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.35 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.45 ms
Hello, Maya!
area = 40
abs(-12) = 12
```

## Block Scope, Shadowing, and Recursion

Every pair of curly braces `{ ... }` creates a **scope**. A variable declared inside a block only lives inside that block—once execution reaches `}`, that variable disappears.

- **Shadowing:** An inner block can declare a new variable with the same name as an outer variable. Inside the inner block, the name refers to the inner variable; when the block ends, the outer variable is untouched.
- **Recursion:** A procedure can call itself! Every recursive procedure needs a **base case** (a condition that stops calling itself), otherwise it will keep calling forever until the program runs out of stack memory ([Chapter 23](/chapters/23-stack-heap-and-allocators/)).

**Listing 8.2: Scope, Shadowing, and Recursion (`code/ch08/02_scope_and_recursion.tnc`)**

```tinoc
import std.io;

proc factorial(n: u64): u64 {
    if n <= 1 {
        return 1;
    }
    return n * factorial(n - 1);
}

proc main(): i32 {
    let x: i32 = 10;
    {
        // Inner block can shadow outer 'x' without changing it
        let x: i32 = 99;
        io.printlnf("inner x = {}", x);
    }
    io.printlnf("outer x = {}", x);

    io.printlnf("5! = {}", factorial(5));
    io.printlnf("10! = {}", factorial(10));
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch08/02_scope_and_recursion.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.40 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.50 ms
inner x = 99
outer x = 10
5! = 120
10! = 3628800
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Keep each procedure focused on one clear job. If a procedure cannot be summarized in one short sentence, split it into two smaller procedures.

</div>
</aside>

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

By default, procedures are private to their file. When you split a project across multiple files in [Chapter 26](/chapters/26-modules-and-imports/), you add `pub proc` (or `pkg proc`) to share them with other modules.

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `code/ch08/01_procs_and_return.tnc` and `code/ch08/02_scope_and_recursion.tnc`.
2. Write a `square(n: i32): i32` procedure and call it with `3`, `-4`, and `12`.
3. Try accessing a variable declared inside `{ let secret = 5; }` from *outside* the braces and read the compiler error.

**Practice**

4. Write `is_even(n: i32): bool` and call it inside a `for 1..=10 -> i` loop.
5. Write `max_of_three(a: i32, b: i32, c: i32): i32`.
6. Write `clamp_i32(x: i32, lo: i32, hi: i32): i32` using early returns (and later compare it with Tinoc's builtin `@clamp(x, lo, hi)`).
7. Write `celsius_to_fahrenheit(c: f64): f64` and `fahrenheit_to_celsius(f: f64): f64`.

**Build It**

8. Write a recursive `sum_to(n: u64): u64` that computes `1 + 2 + ... + n`.
9. Write a recursive `power(base: i64, exp: u32): i64` procedure (`power(2, 10) == 1024`).
10. Write a procedure `is_prime(n: i32): bool` and use it from `main` to print all prime numbers under `50`.

**Challenge**

11. Write a recursive `gcd(a: u64, b: u64): u64` using Euclid's algorithm (`gcd(a, 0) = a`, `gcd(a, b) = gcd(b, a % b)`).
12. Write a recursive `fib(n: u64): u64` and compare how fast it runs for `n = 10` vs. `n = 35`. Then write a loop version of `fib` and see why the loop is much faster!

</div>
</aside>
{% endraw %}
