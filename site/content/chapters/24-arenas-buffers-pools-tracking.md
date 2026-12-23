+++
title = "24. Arenas, Fixed Buffers, Pools, and Leak Tracking"
description = "Eliminate individual frees with Arena and scratch temp checkpoints, allocate on the stack with FixedBufferAllocator, reuse blocks with PoolAllocator, and catch leaks with TrackingAllocator."
weight = 24

[extra]
part = 5
part_label = "Part V · Generics, Comptime & Allocators"
short_label = "24. Arenas, Fixed Buffers, Pools, and Leak Tracking"
+++
{% raw %}
# Chapter 24: Arenas, Fixed Buffers, Pools, and Leak Tracking

Calling `alloc` and `free` one object at a time works, **but** in real systems—compilers, web servers, game loops, parsers—objects are almost always born together and die together (for example, everything created during a single HTTP request or game frame).

`std.mem` ships with **four specialized allocators** that all plug into the exact same `mem.Allocator` interface from [Chapter 23](/chapters/23-stack-heap-and-allocators/)!

## Linear Arenas (`mem.Arena`) and Scratch Checkpoints

An **`Arena`** grabs one big chunk of memory up front (or wraps an existing slice via `Arena.from_buf(buf)`). Each allocation simply bumps an offset pointer forward—taking just a few CPU instructions!

- **Fallible creation & stack backing:** Use `Arena.try_create(cap)` to handle out-of-memory errors with `MemErr!Arena`, or `Arena.from_buf(buf)` to wrap a stack slice (`owns_backing = false`, so you do not need `destroy()`). You can also expose any `Arena` as a standard `mem.Allocator` via `arena.allocator()` and check free space with `arena.remaining()`.
- **No individual frees needed:** When the request or phase finishes, one call to `arena.destroy()` (or `arena.reset()` to reuse the memory from offset `0`) frees **thousands** of allocations instantly!
- **Temporary scratch checkpoints (`arena.temp()`):** Need temporary working memory inside a function without wasting arena space? Call `let scratch = arena.temp();`, allocate freely, and call `scratch.end();` to rewind the arena back to the exact byte where you started!

**Listing 24.1: `Arena`, Scratch `temp()`, and `reset()` (`code/ch24/01_arena_and_temp.tnc`)**

```tinoc
import std.io;
import std.mem;

proc main(): i32 {
    // 64 KB linear arena: super fast bump allocation, freed all at once!
    mut arena = mem.Arena.create(mem.kb(64));
    defer arena.destroy();

    let perm: []mut i32 = arena.alloc_slice(i32, 4);
    perm[0] = 10;
    perm[1] = 20;
    perm[2] = 30;
    perm[3] = 40;
    io.println("used after perm slice: ", arena.used(), " bytes");

    // Temporary scratch checkpoint: everything allocated inside rolls back at end()
    let scratch = arena.temp();
    let tmp_buf: []mut u8 = arena.alloc_slice(u8, 1024);
    tmp_buf[0] = 99;
    io.println("used inside scratch:   ", arena.used(), " bytes");
    scratch.end();

    io.println("used after scratch:    ", arena.used(), " bytes");
    io.println("perm[3] still intact:  ", perm[3]);

    // Reset reuses the whole arena buffer from offset 0 without OS calls
    arena.reset();
    io.println("used after reset:      ", arena.used(), " bytes");
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch24/01_arena_and_temp.tnc
  ╭─[ debug · builtin ]
  ├─ front   13.70 ms  lex · parse · sema · codegen
  ├─ cc       2.75 ms  <jit>
  ╰─ ok      16.45 ms
used after perm slice: 16 bytes
used inside scratch:   1040 bytes
used after scratch:    16 bytes
perm[3] still intact:  40
used after reset:      0 bytes
```

## `FixedBufferAllocator`, `PoolAllocator`, and `TrackingAllocator`

Choosing the right allocator gives you big speedups with zero changes to the rest of your code (because all three expose `.allocator(): mem.Allocator`):

| Allocator | Backed by | Best for |
| :--- | :--- | :--- |
| `Arena` | Heap or slice | Per-request / per-frame bulk allocations freed together |
| `FixedBufferAllocator` | Any `[]mut u8` (even on the stack!) | Zero-heap-syscall code, embedded targets, tight budgets |
| `PoolAllocator` | Any `[]mut u8` + fixed `block_size` | O(1) allocation & recycling of same-sized objects (nodes, bullets) |
| `TrackingAllocator` | Wraps any parent `Allocator` | Automated tests & debugging to catch memory leaks (`has_leaks()`, `leaked_count()`, `leaked_bytes()`) |

Both `FixedBufferAllocator` and `PoolAllocator` also provide `.reset()` to wipe and reuse their backing buffer in O(1) without touching the OS, and `TrackingAllocator` stores its `parent` allocator and tracks exact counters (`alloc_count`, `free_count`, `realloc_count`, `live_bytes`, `peak_bytes`, `total_bytes`) alongside `has_leaks()`, `leaked_count()`, and `leaked_bytes()`.

**Listing 24.2: Fixed Buffer, Pool, and Leak Tracking (`code/ch24/02_fixed_pool_tracking.tnc`)**

```tinoc
import std.io;
import std.mem;

proc main(): i32 {
    // 1. FixedBufferAllocator: 100% stack memory, ZERO heap syscalls
    mut stack_mem: [256]u8 = [];
    mut fba = mem.FixedBufferAllocator.init(stack_mem[..]);
    let fa: mem.Allocator = fba.allocator();
    let buf: []mut i32 = fa.alloc_slice(i32, 8);
    buf[0] = 77;
    io.println("FixedBuffer used = ", fba.used(), " / ", fba.cap(), " bytes, buf[0] = ", buf[0]);

    // 2. PoolAllocator: O(1) fixed-size block recycling
    mut pool_mem: [256]u8 = [];
    mut pool = mem.PoolAllocator.init(pool_mem[..], 32);
    let pa: mem.Allocator = pool.allocator();
    let b1 = pa.alloc(32, 8);
    let b2 = pa.alloc(32, 8);
    io.println("Pool blocks: ", pool.used_blocks(), " / ", pool.total_blocks());
    pa.free(b1, 32, 8);
    pa.free(b2, 32, 8);
    io.println("Pool after free: ", pool.used_blocks(), " used");

    // 3. TrackingAllocator: built-in leak detector wrapping heap_allocator()
    mut tracker = mem.TrackingAllocator.init(mem.heap_allocator());
    let ta: mem.Allocator = tracker.allocator();
    let items: []mut i32 = ta.alloc_slice(i32, 10);
    io.println("before free -> has_leaks: ", tracker.has_leaks(), ", bytes: ", tracker.leaked_bytes());
    ta.free_slice(items);
    io.println("after free  -> has_leaks: ", tracker.has_leaks(), ", bytes: ", tracker.leaked_bytes());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch24/02_fixed_pool_tracking.tnc
  ╭─[ debug · builtin ]
  ├─ front   14.30 ms  lex · parse · sema · codegen
  ├─ cc       2.90 ms  <jit>
  ╰─ ok      17.20 ms
FixedBuffer used = 32 / 256 bytes, buf[0] = 77
Pool blocks: 2 / 8
Pool after free: 0 used
before free -> has_leaks: true, bytes: 40
after free  -> has_leaks: false, bytes: 0
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Wrap `mem.heap_allocator()` in a `TrackingAllocator` inside your `#test` blocks ([Chapter 29](/chapters/29-testing-lsp-and-build-modes/)) and end each test with `@assert(!tracker.has_leaks());`—that turns every unit test into an automatic leak test!

</div>
</aside>

## Common Compile-Time Mistake: Immutable `Arena`

Allocating from an `Arena` updates its internal byte offset, so the `Arena` variable must be declared with `mut` (not `let`).

**Listing 24.3: Intentionally Failing — Allocating from `let arena` (`code/ch24/fail_01_immutable_arena.tnc`)**

```tinoc
import std.io;
import std.mem;

proc main(): i32 {
    // Compile error: allocating from an Arena mutates its internal offset, so it must be `mut`
    let arena = mem.Arena.create(mem.kb(4));
    let p = arena.alloc_one(i32);
    io.println(p.*);
    return 0;
}
```

Compiler error:

```text
error[SEMA]: cannot call '&mut' receiver method on an immutable value
  ╭─[ code/ch24/fail_01_immutable_arena.tnc:7:13 ]
  │
6 │     let arena = mem.Arena.create(mem.kb(4));
  │     ────┬────
  │         ╰── variable declared here
7 │     let p = arena.alloc_one(i32);
  │             ^^^^^ cannot call '&mut' receiver method on an immutable value
  │
  ╰─ help:     declare with 'mut' to allow mutable borrowing
```

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Create a 4 KB `Arena`, allocate two `i64` values with `alloc_one`, print `arena.used()` and `arena.remaining()`, and clean up with `defer arena.destroy();`.
2. Create an `Arena` backed by a `[128]u8` stack array using `mem.Arena.from_buf(buf[..])` (no `destroy()` needed!).
3. Run `make_squares` from [Chapter 23](/chapters/23-stack-heap-and-allocators/) using `fba.allocator()` from a `FixedBufferAllocator`—zero heap allocations!
4. Allocate 2 items with a `TrackingAllocator`, free only 1, and print `tracker.leaked_count()` and `tracker.leaked_bytes()`.

**Practice**

5. Use `arena.temp()` inside a `for` loop running 5 times, allocating 512 bytes each iteration and calling `t.end()` at the end of each iteration—confirm `arena.used()` never grows!
6. Use `string.concat(&mut arena, "hello, ", "arena")` and `string.to_upper_ascii(&mut arena, ...)` from [Chapter 13](/chapters/13-strings-bytes-and-utf8/) and print the result.
7. Allocate all 8 blocks from a `PoolAllocator` (`[256]u8`, `block_size = 32`), verify `used_blocks() == 8`, free 3 of them, and allocate 3 again.
8. Test `fba.allocator().try_alloc_slice(u8, 1000)` on a 256-byte `FixedBufferAllocator` and catch the `MemErr` to print `@error_name(e)`.

**Build It**

9. **Frame Allocator Loop:** Simulate 10 game frames using a single `Arena`: allocate 3 temporary arrays per frame, print `arena.used()`, and call `arena.reset()` at the end of every frame.
10. **Leak-Checked `Vec`:** Create a `Vec(i32).init_in(ta)` ([Chapter 25](/chapters/25-standard-collections/)) backed by a `TrackingAllocator`, push 50 integers, call `deinit()`, and assert `!tracker.has_leaks()`.
11. **Arena String Builder:** Use `string.join(&mut arena, parts[..], " | ")` on a `[4]str` array and free everything with one `arena.destroy()`.

**Challenge**

12. **Nested Temp Checkpoints:** Create an outer `temp()` checkpoint, allocate 64 bytes, create an inner `temp()` checkpoint, allocate 128 bytes, end inner, verify `used()`, then end outer and verify `used()` returns to 0.
13. **Pool-Backed Object Recycling:** Allocate and recycle 100 `struct Particle { x: f64; y: f64; vx: f64; vy: f64; }` objects (32 bytes each) through a 10-block `PoolAllocator` without ever hitting the OS heap.

</div>
</aside>
{% endraw %}
