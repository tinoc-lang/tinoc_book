+++
title = "17. Multi-Pointers and Memory Ops"
description = "Index raw buffers with multi-pointers ([*]T and [*]mut T), slice them back safely, and perform low-level byte operations with std.mem."
weight = 17

[extra]
part = 4
part_label = "Part IV · Pointers, Safety & Error Handling"
short_label = "17. Multi-Pointers and Memory Ops"
+++
{% raw %}
# Chapter 17: Multi-Pointers and Memory Ops

In [Chapter 16](/chapters/16-references-and-raw-pointers/), we saw that `*T` points to **one** value (or `nullptr`). You cannot index `*T` with `p[i]` because it represents a single item, not an array.

When you talk to C libraries, operating system APIs, or build your own allocators and collections ([Chapter 23](/chapters/23-stack-heap-and-allocators/) and [Chapter 25](/chapters/25-standard-collections/)), you often receive a raw pointer to **many** contiguous items with no length bundled inside it.

Tinoc gives that concept its own explicit type: the **multi-pointer**.

## Multi-Pointers (`[*]T` and `[*]mut T`)

| Type | Points to | Knows length? | Supports `p[i]`? | Size (64-bit) |
| :--- | :--- | :--- | :--- | :--- |
| `*T` / `*mut T` | Single item | No | No | 8 bytes |
| `[*]T` / `[*]mut T` | Unknown number of items | No | Yes | 8 bytes |
| `[]T` / `[]mut T` | Slice (pointer + length) | Yes (`.len`) | Yes | 16 bytes |

Here is why having both types helps:

- A **slice** (`[]T`) is your safe default in Tinoc because it carries `.len`. In debug builds, out-of-bounds slice indexing traps immediately; in `--release` builds, slice bounds checks clamp or drop out-of-range operations.
- A **multi-pointer** (`[*]T`) is an 8-byte raw address for C ABI boundaries and low-level buffers where the length is tracked separately. Multi-pointer indexing is always unchecked in every build mode.
- You can convert a multi-pointer back into a safe slice whenever you know the bounds: `let tail: []i32 = mp[2..5];`.

**Listing 17.1: Multi-Pointers, Indexing, and Re-Slicing (`code/ch17/01_multi_pointers.tnc`)**

```tinoc
import std.io;

// Multi-pointer + explicit length (common when talking to C APIs)
proc sum_raw(p: [*]i32, len: usize): i32 {
    mut total: i32 = 0;
    for mut i: usize = 0; i < len; i += 1 {
        total += p[i];
    }
    return total;
}

proc scale_raw(p: [*]mut i32, len: usize, factor: i32): void {
    for mut i: usize = 0; i < len; i += 1 {
        p[i] *= factor;
    }
}

proc main(): i32 {
    mut nums: [5]i32 = [2, 4, 6, 8, 10];
    let view: []mut i32 = nums[..];

    // Obtain a mutable multi-pointer from a mutable slice
    let mp: [*]mut i32 = view.ptr;
    io.println("sizeof([*]i32) = ", @size_of([*]i32), " bytes");
    io.println("sum before: ", sum_raw(mp, nums.len));

    scale_raw(mp, nums.len, 3);
    io.println("sum after:  ", sum_raw(mp, nums.len));

    // Re-slice a multi-pointer back into a safe Tinoc slice
    let tail: []i32 = mp[2..5];
    io.println("tail len = ", tail.len, ", items = ", tail[0], ", ", tail[1], ", ", tail[2]);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch17/01_multi_pointers.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.35 ms  lex · parse · sema · codegen
  ├─ cc       2.15 ms  <jit>
  ╰─ ok      11.50 ms
sizeof([*]i32) = 8 bytes
sum before: 30
sum after:  90
tail len = 3, items = 18, 24, 30
```

Notice how `mp` (`[*]mut i32`) automatically passed into `sum_raw` expecting read-only `[*]i32`—mutable pointers always coerce safely to read-only pointers, never the other way around.

## Low-Level Memory Operations (`std.mem`)

When working directly with raw bytes or building data structures, `std.mem` gives you fast, C-equivalent memory primitives plus handy alignment math:

- **Byte operations:** `mem.copy(dst, src, len)` (non-overlapping), `mem.move_bytes(dst, src, len)` (overlap-safe), `mem.set(dst, byte, len)`, `mem.zero(dst, len)`, `mem.eql(a, b, len)`, `mem.swap_bytes(a, b, len)`
- **Generic swap:** `mem.swap(&mut a, &mut b)` (works on any type `$T`)
- **Alignment & size helpers:** `mem.align_up(val, align)`, `mem.align_down(val, align)`, `mem.is_power_of_two(x)`, `mem.kb(n)`, `mem.mb(n)`, `mem.gb(n)`

**Listing 17.2: Raw Memory Operations with `std.mem` (`code/ch17/02_std_mem_ops.tnc`)**

```tinoc
import std.io;
import std.mem;

proc main(): i32 {
    let src: [4]u8 = [10, 20, 30, 40];
    mut dst: [4]u8 = [];
    let dst_view: []mut u8 = dst[..];
    let src_view: []u8 = src[..];

    // Raw byte copy and equality check
    mem.copy(@cast(*mut void, dst_view.ptr), @cast(*void, src_view.ptr), 4);
    io.println("equal after copy: ", mem.eql(@cast(*void, src_view.ptr), @cast(*void, dst_view.ptr), 4));

    // Fill every byte with 0xFF, then zero it back out
    mem.set(@cast(*mut void, dst_view.ptr), 255, 4);
    io.println("after set(255):   dst[0] = ", dst[0], ", dst[3] = ", dst[3]);

    mem.zero(@cast(*mut void, dst_view.ptr), 4);
    io.println("after zero:       dst[0] = ", dst[0], ", dst[3] = ", dst[3]);

    // Generic swap and alignment helpers
    mut a: i32 = 100;
    mut b: i32 = 200;
    mem.swap(&mut a, &mut b);
    io.println("swapped: a = ", a, ", b = ", b);
    io.println("align_up(19, 8) = ", mem.align_up(19, 8));
    io.println("is_power_of_two(64) = ", mem.is_power_of_two(64));
    io.println("4 KB = ", mem.kb(4), " bytes");
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch17/02_std_mem_ops.tnc
  ╭─[ debug · builtin ]
  ├─ front   13.80 ms  lex · parse · sema · codegen
  ├─ cc       2.75 ms  <jit>
  ╰─ ok      16.55 ms
equal after copy: true
after set(255):   dst[0] = 255, dst[3] = 255
after zero:       dst[0] = 0, dst[3] = 0
swapped: a = 200, b = 100
align_up(19, 8) = 24
is_power_of_two(64) = true
4 KB = 4096 bytes
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Whenever you already have slices (`[]T` / `[]mut T`), prefer `slice.copy`, `slice.fill`, and `slice.eq` from [Chapter 12](/chapters/12-slices-and-std-slice/). Reach for `mem.copy` / `mem.set` when you are working with untyped `*mut void` buffers or custom allocators ([Chapter 24](/chapters/24-arenas-buffers-pools-tracking/)).

</div>
</aside>

## Common Compile-Time Mistake: Mutating a Read-Only Multi-Pointer

Just like `*T` and `[]T`, a read-only multi-pointer `[*]T` blocks all writes at compile time.

**Listing 17.3: Intentionally Failing — Writing Through `[*]i32` (`code/ch17/fail_01_mutate_const_mptr.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    mut nums: [3]i32 = [1, 2, 3];
    let p: [*]i32 = nums[..].ptr;
    p[0] = 99; // Compile error: p is a read-only multi-pointer ([*]i32)
    io.println(nums[0]);
    return 0;
}
```

Compiler error:

```text
error[SEMA]: cannot assign to immutable value
  ╭─[ code/ch17/fail_01_mutate_const_mptr.tnc:6:5 ]
  │
5 │     let p: [*]i32 = nums[..].ptr;
6 │     p[0] = 99; // Compile error: p is a read-only multi-pointer ([*]i32)
  │     ^^^^ cannot assign to immutable value
  │     ╰── pointer/slice here
  ╰─
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

Multi-pointers do **not** know how long the buffer is. Reading or writing past the real length (`p[len]`) corrupts neighboring memory. Always re-slice a multi-pointer into `[]T` or `[]mut T` as early as possible at your C boundary!

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Obtain a `[*]u8` multi-pointer from `"Tinoc".ptr` and print each byte in a loop from `0` to `5`.
2. Re-slice `"Hello, Tinoc".ptr` with `[7..12]` into a `[]u8` slice and verify its `.len` is `5`.
3. Print `mem.align_up(1, 16)`, `mem.align_up(16, 16)`, and `mem.align_down(31, 16)`.
4. Use `mem.swap` to swap two `f64` variables and print them before and after.

**Practice**

5. Write `fill_raw(p: [*]mut u8, len: usize, val: u8): void` and use it to fill a `[8]u8` buffer with `42`.
6. Use `mem.move_bytes` to shift the first 4 bytes of `[1, 2, 3, 4, 0, 0]` right by 2 positions (into indices `2..6`) safely despite the overlapping memory!
7. Use `mem.index_of_byte` to find the index of `'c'` (`99`) inside a `[5]u8` array of `"tinoc"` bytes.
8. Print `mem.kb(1)`, `mem.mb(1)`, and `mem.gb(1)` and check `mem.is_power_of_two` on `0`, `1`, `12`, and `1024`.

**Build It**

9. **Struct Byte Inspector:** Create a `struct Pair { a: u16; b: u16; }`, cast `@cast(*void, &pair)` to `[*]u8`, and print all 4 raw bytes of the struct in memory.
10. **Raw C-String Length:** Write `cstr_len(p: [*]u8): usize` that counts bytes starting from `p[0]` until it hits the null terminator `0` (`'\0'`). Test it on `[72, 105, 0]`.
11. **Buffer Wipe:** Write `secure_wipe(buf: []mut u8): void` using `mem.zero` and verify every byte is `0` afterward.

**Challenge**

12. **In-Place Swap of Two Buffers:** Given two `[4]i32` arrays, use `mem.swap_bytes` to swap their entire contents in one call (`4 * @size_of(i32)` bytes).
13. **Aligned Offset Calculator:** Given a list of 4 allocation sizes `[3, 17, 8, 5]`, compute each allocation's 8-byte-aligned starting offset inside a single flat byte buffer using `mem.align_up`.

</div>
</aside>
{% endraw %}
