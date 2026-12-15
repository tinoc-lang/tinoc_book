+++
title = "12. Slices and std.slice"
description = "Work with flexible views into arrays using slices, distinguish []T from []mut T, and master std.slice algorithms."
weight = 12

[extra]
part = 3
part_label = "Part III · Compound Data & Text"
short_label = "12. Slices and std.slice"
+++
{% raw %}
# Chapter 12: Slices and `std.slice`

In [Chapter 11](/chapters/11-fixed-arrays/), we saw a strict rule of fixed-size arrays: a procedure expecting `[4]i32` refuses to accept `[3]i32` or `[10]i32`. Writing a separate `sum_three`, `sum_four`, and `sum_ten` would be painful.

Tinoc solves this with **slices**.

## What Is a Slice?

A slice is a lightweight **view** into a contiguous sequence of elements—usually part or all of an array, or heap memory owned by a `Vec` ([Chapter 25](/chapters/25-standard-collections/)).

Under the hood, a slice is a tiny **fat pointer** made of just two fields:

- `ptr` — the memory address of the first visible element (8 bytes on 64-bit).
- `len` — how many elements are in this view (`usize`, 8 bytes on 64-bit).

That means **every slice is always 16 bytes** on a 64-bit machine, whether it points to 3 integers or 3 million integers! Passing a slice copies only those 16 bytes, never the underlying elements.

Tinoc has two slice types:

| Type | Meaning | Can read elements? | Can modify elements? |
| :--- | :--- | :--- | :--- |
| `[]T` | Read-only slice | Yes | No |
| `[]mut T` | Mutable slice | Yes | Yes |

### Slicing Syntax

You create a slice from an array (or from another slice) with `[start..end]`. The `start` index is **included** and the `end` index is **excluded**:

- `data[..]` — the entire array (`0` to `data.len`)
- `data[..3]` — indices `0, 1, 2`
- `data[2..5]` — indices `2, 3, 4`
- `data[4..]` — index `4` through the end

A mutable slice (`[]mut T`) automatically coerces to a read-only slice (`[]T`) when you pass it to a procedure that only needs to read.

**Listing 12.1: Slices, Sub-Slices, and Coercion (`code/ch12/01_slices_basics.tnc`)**

```tinoc
import std.io;

// Accepts ANY length of i32 slice (read-only view)
proc sum_slice(xs: []i32): i32 {
    mut total: i32 = 0;
    for mut i: usize = 0; i < xs.len; i += 1 {
        total += xs[i];
    }
    return total;
}

// Accepts a mutable slice view and adds delta to each element
proc add_all(xs: []mut i32, delta: i32): void {
    for mut i: usize = 0; i < xs.len; i += 1 {
        xs[i] += delta;
    }
}

proc main(): i32 {
    mut data: [6]i32 = [10, 20, 30, 40, 50, 60];

    io.println("sizeof([]i32) = ", @size_of([]i32), " bytes");
    io.println("full sum:    ", sum_slice(data[..]));
    io.println("first 3:     ", sum_slice(data[..3]));
    io.println("middle 2..5: ", sum_slice(data[2..5]));
    io.println("last 2:      ", sum_slice(data[4..]));

    // Mutate only the middle three elements via a mutable slice
    let mid: []mut i32 = data[1..4];
    add_all(mid, 5);

    // []mut i32 automatically coerces to read-only []i32
    io.println("middle sum after +5: ", sum_slice(mid));
    io.println("data[1..4] = ", data[1], ", ", data[2], ", ", data[3]);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch12/01_slices_basics.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.12 ms  lex · parse · sema · codegen
  ├─ cc       2.15 ms  <jit>
  ╰─ ok      11.27 ms
sizeof([]i32) = 16 bytes
full sum:    210
first 3:     60
middle 2..5: 120
last 2:      110
middle sum after +5: 105
data[1..4] = 25, 35, 45
```

Look closely at the last line: modifying `mid` modified `data[1]`, `data[2]`, and `data[3]` directly, because `mid` is a window into `data`, not a separate copy.

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

**Already know Go or Rust?** Tinoc slices work like Rust's `&[T]` / `&mut [T]` and Go's `[]T`—except Tinoc slices do **not** have a hidden capacity field or `append`. Slices are purely non-owning views. For a growable list, see `Vec` in [Chapter 25](/chapters/25-standard-collections/).

</div>
</aside>

## Standard Library Slice Tools (`std.slice`)

You rarely need to write your own sorting, searching, or deduplication loops. Importing `std.slice` gives you generic algorithms that work on slices of any compatible element type (we will learn how to write your own generic procedures with `$T` in [Chapter 21](/chapters/21-generic-procedures-and-types/)):

- **Sorting & Ordering:** `slice.sort`, `slice.sort_by`, `slice.is_sorted`, `slice.reverse`, `slice.rotate_left`
- **Searching & Testing:** `slice.binary_search`, `slice.index_of`, `slice.last_index_of`, `slice.contains`, `slice.count`, `slice.eq`, `slice.starts_with`, `slice.ends_with`
- **Aggregates & Edits:** `slice.sum`, `slice.min_val`, `slice.max_val`, `slice.fill`, `slice.copy`, `slice.swap_at`, `slice.dedup`

Procedures like `binary_search`, `min_val`, and `max_val` return an `Option` value because an item might not be found (or the slice might be empty). We cover `Option` in depth in [Chapter 18](/chapters/18-option-missing-values/) and [Chapter 19](/chapters/19-error-unions-try-and-catch/); for now, `.is_some()` checks if a value is present and `.unwrap()` reads it out.

**Listing 12.2: Sorting, Searching, and Deduplicating with `std.slice` (`code/ch12/02_std_slice_ops.tnc`)**

```tinoc
import std.io;
import std.slice;

proc cmp_desc(a: i32, b: i32): i32 {
    if a > b { return -1; }
    if a < b { return 1; }
    return 0;
}

proc print_slice(label: str, xs: []i32): void {
    io.print(label);
    for mut i: usize = 0; i < xs.len; i += 1 {
        if i > 0 { io.print(", "); }
        io.print(xs[i]);
    }
    io.println("");
}

proc main(): i32 {
    mut nums: [7]i32 = [42, 7, 19, 7, 3, 99, 19];
    let view: []mut i32 = nums[..];

    slice.sort(view);
    print_slice("sorted asc:  ", view);
    io.println("is_sorted:   ", slice.is_sorted(view));
    io.println("sum:         ", slice.sum(view));
    io.println("contains 42: ", slice.contains(view, 42));

    let found = slice.binary_search(view, 42);
    if found.is_some() {
        io.println("42 found at index ", found.unwrap());
    }

    let lo = slice.min_val(view);
    let hi = slice.max_val(view);
    if lo.is_some() and hi.is_some() {
        io.println("min = ", lo.unwrap(), ", max = ", hi.unwrap());
    }

    // Remove consecutive duplicates in place
    let unique_len: usize = slice.dedup(view);
    print_slice("deduped:     ", nums[0..unique_len]);

    // Custom sort descending using a function pointer
    let uniq_view: []mut i32 = nums[0..unique_len];
    slice.sort_by(uniq_view, cmp_desc);
    print_slice("sorted desc: ", uniq_view);

    slice.reverse(uniq_view);
    print_slice("reversed:    ", uniq_view);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch12/02_std_slice_ops.tnc
  ╭─[ debug · builtin ]
  ├─ front   14.80 ms  lex · parse · sema · codegen
  ├─ cc       2.95 ms  <jit>
  ╰─ ok      17.75 ms
sorted asc:  3, 7, 7, 19, 19, 42, 99
is_sorted:   true
sum:         196
contains 42: true
42 found at index 5
min = 3, max = 99
deduped:     3, 7, 19, 42, 99
sorted desc: 99, 42, 19, 7, 3
reversed:    3, 7, 19, 42, 99
```

Look how nicely `slice.sort_by(uniq_view, cmp_desc)` connects back to the **function pointers** we learned in [Chapter 10](/chapters/10-methods-and-fn-pointers/)! And notice that we bound `let view: []mut i32 = nums[..];` before calling generic `std.slice` procedures—giving the compiler an explicit mutable slice type makes generic type inference unambiguous.

## Common Compile-Time Mistake: Mutating a Read-Only Slice

If a procedure asks for `[]i32` instead of `[]mut i32`, it promises the caller it will not modify the elements. Trying to write through it is a compile-time error.

**Listing 12.3: Intentionally Failing — Mutating a Read-Only Slice (`code/ch12/fail_01_mutate_readonly_slice.tnc`)**

```tinoc
import std.io;

proc overwrite_first(xs: []i32): void {
    xs[0] = 999; // Compile error: xs is a read-only slice ([]i32)
}

proc main(): i32 {
    mut nums: [3]i32 = [1, 2, 3];
    overwrite_first(nums[..]);
    io.println(nums[0]);
    return 0;
}
```

Compiler error:

```text
error[SEMA]: cannot assign to immutable value
  ╭─[ code/ch12/fail_01_mutate_readonly_slice.tnc:4:5 ]
  │
3 │ proc overwrite_first(xs: []i32): void {
4 │     xs[0] = 999; // Compile error: xs is a read-only slice ([]i32)
  │     ^^^^^ cannot assign to immutable value
  │     ╰── pointer/slice here
5 │ }
  ╰─
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

**Never return a slice to a local array!** A local array inside a procedure disappears the moment that procedure returns. A slice pointing to it would point to invalid stack memory. We will look closely at stack lifetimes in [Chapter 23](/chapters/23-stack-heap-and-allocators/).

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Create a `[8]i32` array, take its first half (`[..4]`) and second half (`[4..]`), and print the sum of each half using `slice.sum`.
2. Use `slice.fill` to set every element of a `[5]i32` array to `-1`, then print it.
3. Check if `[1, 2, 3, 4]` starts with `[1, 2]` and ends with `[3, 4]` using `slice.starts_with` and `slice.ends_with`.
4. Verify with `@size_of([]u8)` and `@size_of([]f64)` that both slice types are the same size in bytes.

**Practice**

5. Write `count_above(xs: []i32, limit: i32): usize` that counts how many elements in a slice are strictly greater than `limit`.
6. Write `scale_slice(xs: []mut f64, factor: f64): void` that multiplies every element in place by `factor`.
7. Use `slice.copy` to copy a 3-element slice into the middle of a zero-initialized `[7]i32` buffer (`buf[2..5]`).
8. Use `slice.rotate_left` on `[1, 2, 3, 4, 5]` by `2` positions and print the result.

**Build It**

9. **Median Finder:** Write a procedure `median(xs: []mut i32): i32` that sorts the slice with `slice.sort` and returns the middle element (or average of the two middle elements for even lengths).
10. **Top-3 Scores:** Given a `[10]i32` array of scores, sort descending with `slice.sort_by` and print only the top 3 using a sub-slice `scores[0..3]`.
11. **Unique Word Lengths:** Given an array of lengths `[8]usize`, sort it, call `slice.dedup`, and print how many distinct lengths exist.

**Challenge**

12. **Sliding Window Maximum:** Write `max_window_sum(xs: []i32, k: usize): i32` that finds the largest sum among all contiguous sub-slices of length `k` (using `xs[i..i + k]`).
13. **Custom Sort by Distance:** Write a comparator `cmp_by_abs(a: i32, b: i32): i32` and use `slice.sort_by` to sort `[-20, 5, -3, 12, -1, 8]` by their distance from zero (`-1, -3, 5, 8, 12, -20`).

</div>
</aside>
{% endraw %}
