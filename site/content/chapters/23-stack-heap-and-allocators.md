+++
title = "23. Stack, Heap, and Allocator"
description = "Understand stack vs. heap memory, allocate and free dynamically with mem.heap_allocator(), and write allocator-agnostic procedures."
weight = 23

[extra]
part = 5
part_label = "Part V · Generics, Comptime & Allocators"
short_label = "23. Stack, Heap, and Allocator"
+++
{% raw %}
# Chapter 23: Stack, Heap, and `Allocator`

Up to now, almost every variable we created lived on the **stack**. Stack memory is blazing fast and cleaned up automatically when a procedure returns, **but** it has two limits:

1. Its size must be known at compile time (like `[5]i32`).
2. It disappears the moment the procedure returns.

When you need memory whose size is only known at **runtime** (like reading a file of unknown length or growing a list as users add items) or data that outlives the procedure that created it, you allocate on the **heap**.

## Tinoc's Explicit `Allocator` Interface

Many languages hide heap allocations behind a single invisible global allocator. Tinoc takes a cleaner, systems-first approach: **`std.mem.Allocator`**.

An `Allocator` is a lightweight interface struct that any memory strategy can implement—the global OS heap (`mem.heap_allocator()`), a linear `Arena`, a stack-backed `FixedBufferAllocator`, a `PoolAllocator`, or a leak-detecting `TrackingAllocator` ([Chapter 24](/chapters/24-arenas-buffers-pools-tracking/)).

### Essential `Allocator` Receiver Procedures

| Allocation | Matching cleanup | What it manages |
| :--- | :--- | :--- |
| `alloc.alloc_one($T)` / `try_alloc_one($T)` | `alloc.destroy_one(ptr)` | A single heap value (`*mut $T`) |
| `alloc.alloc_slice($T, len)` / `try_alloc_slice($T, len)` | `alloc.free_slice(slice)` | A dynamic slice (`[]mut $T`) |
| `alloc.dupe($T, src)` | `alloc.free_slice(slice)` | A heap copy of any slice |
| `alloc.dupe_str(s)` | `alloc.free_str(s)` | A heap copy of a `str` |
| `alloc.alloc(size, align)` / `try_alloc(...)` | `alloc.free(ptr, size, align)` | Untyped raw bytes (`*mut void`) |
| `alloc.realloc(ptr, old, new, align)` / `try_realloc(...)` | `alloc.free(ptr, new, align)` | Resizes an existing raw allocation |

Always pair every allocation with **`defer`** (or **`errdefer`** when returning ownership, [Chapter 20](/chapters/20-cleanup-defer-and-errdefer/)) on the very next line!

**Listing 23.1: Dynamic Allocation with `mem.heap_allocator()` (`code/ch23/01_heap_allocator.tnc`)**

```tinoc
import std.io;
import std.mem;

struct Player {
    hp: i32;
    level: u32;
}

proc main(): i32 {
    let alloc: mem.Allocator = mem.heap_allocator();

    // 1. Allocate a single struct on the heap
    let p: *mut Player = alloc.alloc_one(Player);
    defer alloc.destroy_one(p);
    p.*.hp = 100;
    p.*.level = 5;
    io.println("player: hp=", p.*.hp, ", level=", p.*.level);

    // 2. Allocate a dynamically sized slice on the heap
    let nums: []mut i32 = alloc.alloc_slice(i32, 5);
    defer alloc.free_slice(nums);
    for mut i: usize = 0; i < nums.len; i += 1 {
        nums[i] = @cast(i32, (i + 1) * 10);
    }
    io.println("heap slice[0..5]: ", nums[0], ", ", nums[2], ", ", nums[4]);

    // 3. Duplicate a string onto the heap
    let copy: str = alloc.dupe_str("tinoc-heap");
    defer alloc.free_str(copy);
    io.println("duped str: ", copy, " (len=", copy.len, ")");
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch23/01_heap_allocator.tnc
  ╭─[ debug · builtin ]
  ├─ front   14.10 ms  lex · parse · sema · codegen
  ├─ cc       2.85 ms  <jit>
  ╰─ ok      16.95 ms
player: hp=100, level=5
heap slice[0..5]: 10, 30, 50
duped str: tinoc-heap (len=10)
```

## Writing Allocator-Agnostic Procedures

The real superpower of `mem.Allocator` is **dependency injection**: when a procedure takes `alloc: mem.Allocator` as its first parameter, the **caller** decides where the memory comes from!

- In production, the caller can pass `mem.heap_allocator()` or a fast `Arena`.
- In tests, the caller can pass a `TrackingAllocator` to prove your code has **zero memory leaks**!
- In embedded or hot loops, the caller can pass a `FixedBufferAllocator` backed by stack memory!

Under the hood, `mem.Allocator` is a plain four-field struct (`ctx: *mut void`, `alloc_fn`, `realloc_fn`, and `free_fn`), so passing it by value is cheap and writing your own custom allocator is straightforward. Use `try_alloc_slice` / `try_alloc_one` / `try_realloc` whenever you want allocation failures returned as a **`mem.MemErr`** error union (`OutOfMemory`, `InvalidAlign`, `Overflow`, `BufferTooSmall`, see [Chapter 19](/chapters/19-error-unions-try-and-catch/)).

**Listing 23.2: Allocator-Agnostic `make_squares` (`code/ch23/02_allocator_injection.tnc`)**

```tinoc
import std.io;
import std.mem;

// Allocator-agnostic procedure: works with heap, arena, fixed buffer, or tracker!
proc make_squares(alloc: mem.Allocator, count: usize): mem.MemErr![]mut i32 {
    let out: []mut i32 = try alloc.try_alloc_slice(i32, count);
    for mut i: usize = 0; i < count; i += 1 {
        let n: i32 = @cast(i32, i + 1);
        out[i] = n * n;
    }
    return out;
}

proc main(): i32 {
    let heap = mem.heap_allocator();

    let sq = make_squares(heap, 6) catch -> e {
        io.println("alloc failed: ", @error_name(e));
        return 1;
    };
    defer heap.free_slice(sq);

    io.print("squares: ");
    for mut i: usize = 0; i < sq.len; i += 1 {
        if i > 0 { io.print(", "); }
        io.print(sq[i]);
    }
    io.println("");
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch23/02_allocator_injection.tnc
  ╭─[ debug · builtin ]
  ├─ front   13.95 ms  lex · parse · sema · codegen
  ├─ cc       2.80 ms  <jit>
  ╰─ ok      16.75 ms
squares: 1, 4, 9, 16, 25, 36
```

## Common Compile-Time Mistake: Mixing `destroy_one` and `free_slice`

Because Tinoc's `Allocator` Receiver Procedures are typed with `$T`, passing a single-item `*mut i32` pointer to `free_slice` is caught right at compile time instead of crashing at runtime!

**Listing 23.3: Intentionally Failing — Wrong Free Procedure (`code/ch23/fail_01_wrong_free_call.tnc`)**

```tinoc
import std.io;
import std.mem;

proc main(): i32 {
    let alloc = mem.heap_allocator();
    let p: *mut i32 = alloc.alloc_one(i32);
    // Compile error: free_slice expects []mut $T, not *mut i32 (use destroy_one)
    alloc.free_slice(p);
    return 0;
}
```

Compiler error:

```text
error[TYPE]: argument type does not match generic parameter pattern
  ╭─[ code/ch23/fail_01_wrong_free_call.tnc:8:22 ]
  │
7 │     // Compile error: free_slice expects []mut $T, not *mut i32 (use destroy_one)
8 │     alloc.free_slice(p);
  │                      ^ argument type does not match generic parameter pattern
  │
  ╰─ found:    *mut i32
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

Always free memory with the **same** `Allocator` that allocated it, and never use a pointer or slice after freeing it (**use-after-free**). In [Chapter 24](/chapters/24-arenas-buffers-pools-tracking/), we will see how `Arena` and `TrackingAllocator` make lifetime management much simpler and safer.

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Allocate a single `f64` with `alloc.alloc_one(f64)`, store `3.14`, print it, and free it with `defer alloc.destroy_one(p);`.
2. Allocate a `[]mut i32` of length 8, fill it with `1..8`, print its sum using `slice.sum`, and free it with `defer alloc.free_slice(...)`.
3. Duplicate `"hello"` with `alloc.dupe_str`, print it, and free it with `defer alloc.free_str(...)`.
4. Duplicate a stack array `[4]i32` onto the heap with `alloc.dupe(i32, arr[..])` and verify both are equal with `slice.eq`.

**Practice**

5. Write `make_range(alloc: mem.Allocator, start: i32, count: usize): mem.MemErr![]mut i32` that fills `[start, start+1, ...]`.
6. Write `clone_reversed(alloc: mem.Allocator, src: []i32): mem.MemErr![]mut i32` that allocates a new reversed copy of `src`.
7. Allocate a `struct Config { port: u16; workers: u32; }` on the heap with `try_alloc_one`, set fields, and free with `defer`.
8. Write a procedure that allocates two slices (`a` and `b`) using `errdefer alloc.free_slice(a)` if allocating `b` fails.

**Build It**

9. **Dynamic Matrix:** Write `alloc_matrix(alloc: mem.Allocator, rows: usize, cols: usize): mem.MemErr![]mut f64` storing `rows * cols` floats in row-major order, plus a helper `mat_get(m: []f64, cols: usize, r: usize, c: usize): f64`.
10. **String Joiner:** Write `join_two(alloc: mem.Allocator, a: str, b: str): mem.MemErr![]mut u8` that allocates `a.len + b.len` bytes and copies both strings into it with `mem.copy`.
11. **Filtered Copy:** Write `filter_positive(alloc: mem.Allocator, xs: []i32): mem.MemErr![]mut i32` that counts positive items first, allocates the exact size needed, and copies only positive numbers.

**Challenge**

12. **Heap Linked List:** Rewrite Listing 16.2 using heap-allocated `Node`s (`alloc.alloc_one(Node)`) and write a `free_list(alloc: mem.Allocator, head: *mut Node): void` procedure that frees every node cleanly.
13. **Growable Buffer by Hand:** Allocate a 4-byte buffer with `alloc.alloc(4, 1)`, grow it to 16 bytes with `alloc.realloc(p, 4, 16, 1)`, and free it with `alloc.free(p, 16, 1)`.

</div>
</aside>
{% endraw %}
