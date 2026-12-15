+++
title = "11. Fixed-Size Arrays"
description = "Store fixed-length lists of values on the stack, index them safely, and understand how Tinoc copies arrays."
weight = 11

[extra]
part = 3
part_label = "Part III · Compound Data & Text"
short_label = "11. Fixed-Size Arrays"
+++
{% raw %}
# Chapter 11: Fixed-Size Arrays

So far, every variable we wrote held a single value—one integer, one float, or one boolean. In real programs, you often need a whole group of values of the same type: 5 test scores, 4 temperature readings, or a 3×3 game board.

A **fixed-size array** stores a set number of values of the same type, packed side by side in memory.

## Declaring and Reading Arrays

In Tinoc, an array type puts the length in square brackets **before** the element type:

```tinoc
[5]i32
```

Read `[5]i32` aloud as *"an array of 5 `i32` values"*.

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

**Already know C or C++?** Tinoc puts the size before the type (`[5]i32`), just like Go and Zig, instead of `int a[5]`. This makes complex types like `[2][3]i32` ("2 rows of 3 `i32`s") read cleanly from left to right.

</div>
</aside>

There are two common ways to create a fixed array:

1. **List every item:** `let scores: [5]i32 = [82, 91, 76, 95, 88];`
2. **Zero-initialize all items:** `mut temps: [4]i32 = [];` — every slot starts at `0` (or `0.0` for floats, `false` for booleans).

Every array also has two built-in properties:

- `arr.len` — the number of elements, with type `usize` ([Chapter 2](/chapters/02-bytes-memory-and-types/)).
- `arr.ptr` — a raw pointer to the first element (we will use raw pointers in [Chapter 16](/chapters/16-references-and-raw-pointers/)).

Array indexing starts at **0**, so a 5-element array has valid indices `0`, `1`, `2`, `3`, and `4`.

**Listing 11.1: Fixed-Size Array Basics (`code/ch11/01_arrays_basics.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    // Explicit fixed-size array of 5 integers
    let scores: [5]i32 = [82, 91, 76, 95, 88];
    io.println("count: ", scores.len);
    io.println("first: ", scores[0], ", last: ", scores[4]);

    // Zero-initialized mutable array using []
    mut temps: [4]i32 = [];
    temps[0] = 24;
    temps[1] = 27;
    temps[2] = 30;
    temps[3] = 29;

    mut total: i32 = 0;
    for mut i: usize = 0; i < temps.len; i += 1 {
        total += temps[i];
    }
    io.println("temp sum: ", total);
    io.println("temp avg: ", total / @cast(i32, temps.len));
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch11/01_arrays_basics.tnc
  ╭─[ debug · builtin ]
  ├─ front    8.90 ms  lex · parse · sema · codegen
  ├─ cc       2.05 ms  <jit>
  ╰─ ok      10.95 ms
count: 5
first: 82, last: 88
temp sum: 110
temp avg: 27
```

Notice `@cast(i32, temps.len)` on line 21: `temps.len` is `usize`, while `total` is `i32`. Because Tinoc never guesses numeric conversions ([Chapter 3](/chapters/03-variables-constants-and-casting/)), we cast `temps.len` to `i32` before dividing.

## Arrays Are Values (Not Pointers)

In C, passing an array to a function quietly turns it into a pointer. **Tinoc does not do that.** In Tinoc, a fixed array is a normal value:

- Passing `nums` to `proc f(a: [3]i32)` **copies** all 3 integers. Changing a copy inside `f` does **not** touch the caller's array.
- Passing `&mut nums` to `proc f(a: &mut [3]i32)` passes a mutable reference ([Chapter 9](/chapters/09-value-vs-reference/)), so `a.&[i] *= 2` edits the caller's array directly without copying.

You can also nest arrays to build grids or tables: `[2][3]i32` is an array of 2 rows, where each row is `[3]i32`.

**Listing 11.2: Value Copy vs. Reference and 2D Arrays (`code/ch11/02_arrays_copy_and_2d.tnc`)**

```tinoc
import std.io;

// Takes a fixed array BY VALUE (the whole array is copied)
proc try_zero_copy(a: [3]i32): void {
    mut local = a;
    local[0] = 0;
    io.println("inside copy:     ", local[0], ", ", local[1], ", ", local[2]);
}

// Takes a mutable reference to a fixed array (edits caller's array)
proc double_in_place(a: &mut [3]i32): void {
    for mut i: usize = 0; i < a.&.len; i += 1 {
        a.&[i] *= 2;
    }
}

proc main(): i32 {
    mut nums: [3]i32 = [10, 20, 30];

    try_zero_copy(nums);
    io.println("after copy call: ", nums[0], ", ", nums[1], ", ", nums[2]);

    double_in_place(&mut nums);
    io.println("after ref call:  ", nums[0], ", ", nums[1], ", ", nums[2]);

    // 2D fixed array: 2 rows, 3 columns
    let grid: [2][3]i32 = [
        [1, 2, 3],
        [4, 5, 6]
    ];

    mut grid_sum: i32 = 0;
    for mut r: usize = 0; r < 2; r += 1 {
        for mut c: usize = 0; c < 3; c += 1 {
            grid_sum += grid[r][c];
        }
    }
    io.println("grid[1][2] = ", grid[1][2], ", sum = ", grid_sum);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch11/02_arrays_copy_and_2d.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.30 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.40 ms
inside copy:     0, 20, 30
after copy call: 10, 20, 30
after ref call:  20, 40, 60
grid[1][2] = 6, sum = 21
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

If you have a large array (say `[1024]f64`), pass it by reference (`&[1024]f64`) or as a **slice** (`[]f64`, covered in [Chapter 12](/chapters/12-slices-and-std-slice/)) so you avoid copying kilobytes of data on every call.

</div>
</aside>

## Common Compile-Time Mistakes

Seeing the compiler catch mistakes early helps you build the right mental model.

### Mistake 1: Changing an Element of a `let` Array

Mutability applies to the entire array. If you declare an array with `let`, you cannot change any of its elements.

**Listing 11.3: Intentionally Failing — Mutating a `let` Array (`code/ch11/fail_01_mutate_let_array.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    let primes: [3]i32 = [2, 3, 5];
    primes[0] = 7; // Compile error: primes is immutable (let)
    io.println(primes[0]);
    return 0;
}
```

Compiler error:

```text
error[SEMA]: cannot assign to immutable value
  ╭─[ code/ch11/fail_01_mutate_let_array.tnc:5:5 ]
  │
3 │ proc main(): i32 {
4 │     let primes: [3]i32 = [2, 3, 5];
  │     ────────┬─────────
  │             ╰── variable declared here
5 │     primes[0] = 7; // Compile error: primes is immutable (let)
  │     ^^^^^^^^^ cannot assign to immutable value
6 │     io.println(primes[0]);
  ╰─
```

### Mistake 2: Mixing Array Sizes

In Tinoc, **the length is part of the type**. `[3]i32` and `[4]i32` are two completely different types.

**Listing 11.4: Intentionally Failing — Size Mismatch (`code/ch11/fail_02_array_size_mismatch.tnc`)**

```tinoc
import std.io;

proc sum_four(a: [4]i32): i32 {
    return a[0] + a[1] + a[2] + a[3];
}

proc main(): i32 {
    let three: [3]i32 = [1, 2, 3];
    // Compile error: [3]i32 is a different type from [4]i32
    io.println(sum_four(three));
    return 0;
}
```

Compiler error:

```text
error[TYPE]: argument type mismatch
   ╭─[ code/ch11/fail_02_array_size_mismatch.tnc:10:25 ]
   │
 3 │ proc sum_four(a: [4]i32): i32 {
   │               ────┬────
   │                   ╰── parameter declared here
...
10 │     io.println(sum_four(three));
   │                         ^^^^^ has type '[3]i32', expected '[4]i32'
   │
   ├─ found:    [3]i32
   ╰─ expected: [4]i32
```

When you want one procedure to work on arrays of **any** length, you use a **slice** (`[]i32`)—which is the exact topic of [Chapter 12](/chapters/12-slices-and-std-slice/).

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

Fixed-size arrays live on the **stack** ([Chapter 23](/chapters/23-stack-heap-and-allocators/)). Their length must be known at compile time. If you need a list that grows or shrinks while the program runs, you will use `Vec` from the standard library in [Chapter 25](/chapters/25-standard-collections/).

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Create a `[5]f64` array of product prices, print its `.len`, and print the first and last prices.
2. Declare a zero-initialized `mut counts: [6]i32 = [];` and print all 6 values to confirm they start at `0`.
3. Use `@size_of([10]u8)` and `@size_of([10]i32)` to verify that an array's byte size equals `N * @size_of(T)`.
4. Write a loop that prints an array of 5 integers in reverse order (from index `4` down to `0`).

**Practice**

5. Write a procedure `min_of_five(a: [5]i32): i32` that returns the smallest value in a 5-element array.
6. Write a procedure `clamp_all(a: &mut [5]i32, lo: i32, hi: i32): void` that replaces any element below `lo` with `lo` and any element above `hi` with `hi`.
7. Create a `[3][3]i32` matrix and compute the sum of its main diagonal (`m[0][0] + m[1][1] + m[2][2]`).
8. Write a procedure `count_even(a: &[6]i32): usize` that counts how many elements in the array are even without copying the array.

**Build It**

9. **Daily Rainfall Tracker:** Store 7 daily rainfall numbers (`[7]f64`), then print the total, average, wettest day index, and driest day index.
10. **Matrix Transpose:** Given a `[2][3]i32` array, build and return a `[3][2]i32` array where rows and columns are swapped (`out[c][r] = in[r][c]`).
11. **Histogram Counter:** Given a `[10]i32` array of quiz scores between `0` and `5`, fill a `[6]i32` frequency array where `freq[s]` counts how many times score `s` appeared.

**Challenge**

12. **In-Place Array Reverse:** Write `reverse_five(a: &mut [5]i32): void` that reverses the array in place using only one temporary `i32` variable (no second array).
13. **Tic-Tac-Toe Row Checker:** Represent a 3×3 board as `[3][3]u8` (using `0` for empty, `1` for X, `2` for O). Write a procedure `winner(b: &[3][3]u8): u8` that checks all 3 rows, 3 columns, and 2 diagonals and returns `1`, `2`, or `0`.

</div>
</aside>
{% endraw %}
