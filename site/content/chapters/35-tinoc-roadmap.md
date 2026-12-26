+++
title = "35. The Tinoc Roadmap (p1/p2 PP and Planned p3 DDPP)"
description = "Understand Tinoc's three-phase evolution: Phase 1 (C + PP), Phase 2 (self-hosted + PP + expanded std), and Phase 3 (planned self-hosted + DDPP)."
weight = 35

[extra]
part = 7
part_label = "Part VII · Real Projects & Roadmap"
short_label = "35. The Tinoc Roadmap (p1/p2 PP and Planned p3 DDPP)"
+++
{% raw %}
# Chapter 35: The Tinoc Roadmap (`p1`/`p2` PP and Planned `p3` DDPP)

Everything you learned in Chapters 1–34—plus the networking, JSON, crypto, concurrency, logging, build-script, and cross-compilation chapters in Part VIII ([Chapters 36–43](/chapters/36-encodings-and-crypto/))—targets **`beta-v1.0-p1`** (`-> v1.0-p1`), which is **Phase 1** of Tinoc's long-term design.

Understanding all three phases helps you write clean, forward-compatible Tinoc code today and know what is coming next.

## The Three Phases of Tinoc

| Phase | Version Line | Compiler Implementation | Core Focus |
| :--- | :--- | :--- | :--- |
| **Phase 1 (`p1`)** | `beta-v1.0-p1` -> `v1.0-p1` | Written in C (zero external deps, C11/C23 output + builtin `libtcc`) | **PP (Procedural Programming):** explicit memory, generics, comptime, allocators, C interop, `std.net`/`std.http`/`std.json`/`std.crypto`/`std.encoding`/`std.sync`/`std.log`, `build.tnc`, workspaces, SHA-256 `tinoc.lock`, and `tinoc target` cross-compilation |
| **Phase 2 (`p2`)** | `v2.0-p2` | **Self-hosted** (compiler rewritten in Tinoc itself) | **PP (Procedural Programming):** bootstrap independence, faster compiler internals using Tinoc's own `Arena`/`StrPool`/`Vec`, native TLS/async I/O, and deeper optimizer passes |
| **Phase 3 (`p3`)** | `v3.0-p3` (planned) | Self-hosted Tinoc compiler | **Planned — DDPP (Data-Driven Procedural Programming):** first-class data-oriented layout tools (such as built-in Struct-of-Arrays / SoA tables, batch pipelines, and cache-friendly transformations) built directly into the language |

### Phase 1 (`p1`): Solid Procedural Foundations (Today)

Phase 1 proves the core language and toolchain in real-world code:
- **Zero hidden control flow:** no hidden allocations, no exceptions, no hidden operator overloads, and explicit `&mut` / `.&` / `.*`.
- **Single-binary toolchain:** compiler, formatter, test runner, LSP, and `tinoc.tncc` package manager all ship in one small executable.
- **Direct C11/C23 interop:** any C library works directly, and `tinoc emit` keeps Tinoc portable across Linux, macOS, Windows, and Termux.

### Phase 2 (`p2`): Self-Hosting, Bigger `std`, and Mature PP

Once `v1.0-p1` is stable, Phase 2 stays a **Procedural Programming (PP)** language while rewriting the Tinoc compiler in Tinoc itself. Self-hosting is the best real-world test: the compiler becomes its own biggest codebase, which helps us improve error messages, compile speed, and the standard library.

### Phase 3 (`p3`, Planned): Data-Driven Procedural Programming (DDPP)

Traditional object-oriented languages group cold metadata and hot numeric fields together inside heap-allocated objects (Array-of-Structs, or **AoS**), causing CPU cache misses when iterating thousands of items.

Planned for `p3`, **Data-Driven Procedural Programming (DDPP)** will flip the design around the data:
- Keep data plain, contiguous, and separated by access pattern (**Struct-of-Arrays**, or **SoA**).
- Write small, focused procedures that transform whole slices of data in tight, cache-friendly loops.
- Manage lifetimes in bulk with `Arena`, `PoolAllocator`, and explicit `Allocator` injection.

## Writing Cache-Friendly SoA in Procedural Tinoc Today (AoS vs. SoA)

Tinoc is not yet a DDPP language—`p1` and `p2` are **Procedural Programming (PP)**, and DDPP arrives in `p3`—but you can still apply cache-friendly layout habits manually in today's procedural Tinoc! Even in `beta-v1.0-p1`, Tinoc's `Arena` and contiguous `[]mut T` slices make writing **Struct-of-Arrays (SoA)** by hand natural and fast.

In Listing 35.1, `ParticleAoS` packs hot physics fields (`x`, `y`, `vx`, `vy`) next to cold metadata (`owner_id`, `flags`), making each struct 40 bytes. `ParticlesSoA` stores each hot field in its own tight contiguous slice so the physics loop streams only the bytes it actually touches.

**Listing 35.1: Manual AoS vs. SoA in Procedural `beta-v1.0-p1` (`code/ch35/01_data_driven_soa.tnc`)**

```tinoc
import std {
    io;
    mem;
    time;
}

// Array-of-Structs (AoS): each particle carries cold metadata beside hot physics fields
struct ParticleAoS {
    x: f64;
    y: f64;
    vx: f64;
    vy: f64;
    owner_id: u32;
    flags: u32;
}

// Struct-of-Arrays (SoA): hot physics fields packed tightly in contiguous slices
struct ParticlesSoA {
    x: []mut f64;
    y: []mut f64;
    vx: []mut f64;
    vy: []mut f64;
    count: usize;
}

proc step_aos(items: []mut ParticleAoS, dt: f64): f64 {
    mut checksum: f64 = 0.0;
    for 0..items.len -> i {
        items[i].x += items[i].vx * dt;
        items[i].y += items[i].vy * dt;
        checksum += items[i].x;
    }
    return checksum;
}

proc step_soa(p: &mut ParticlesSoA, dt: f64): f64 {
    mut checksum: f64 = 0.0;
    for 0..p.&.count -> i {
        p.&.x[i] += p.&.vx[i] * dt;
        p.&.y[i] += p.&.vy[i] * dt;
        checksum += p.&.x[i];
    }
    return checksum;
}

proc main(): i32 {
    const N: usize = 4096;
    mut arena = mem.Arena.create(mem.mb(1));
    defer arena.destroy();
    let a: mem.Allocator = arena.allocator();

    let aos: []mut ParticleAoS = a.alloc_slice(ParticleAoS, N);
    mut soa = ParticlesSoA {
        .x = a.alloc_slice(f64, N),
        .y = a.alloc_slice(f64, N),
        .vx = a.alloc_slice(f64, N),
        .vy = a.alloc_slice(f64, N),
        .count = N,
    };

    for 0..N -> i {
        let f: f64 = @cast(f64, i % 100) * 0.25;
        aos[i] = .{ .x = f, .y = f, .vx = 1.5, .vy = -0.5, .owner_id = 1, .flags = 0 };
        soa.x[i] = f;
        soa.y[i] = f;
        soa.vx[i] = 1.5;
        soa.vy[i] = -0.5;
    }

    let sw_aos = time.Stopwatch.start_new();
    let sum_aos = step_aos(aos, 0.016);
    let aos_us = sw_aos.elapsed().as_us();

    let sw_soa = time.Stopwatch.start_new();
    let sum_soa = step_soa(&mut soa, 0.016);
    let soa_us = sw_soa.elapsed().as_us();

    io.printlnf("Particles: {} | sizeof(ParticleAoS)={} bytes", N, @size_of(ParticleAoS));
    io.printlnf("AoS checksum={} | SoA checksum={}", sum_aos, sum_soa);
    io.printlnf("Both layouts timed cleanly: aos_ok={} soa_ok={} | arena={} bytes",
        aos_us >= 0, soa_us >= 0, arena.used());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch35/01_data_driven_soa.tnc
  ╭─[ debug · gcc ]
  ├─ front   16.42 ms  lex · parse · sema · codegen
  ├─ cc      97.71 ms  .tinoc/bin/01_data_driven_soa
  ╰─ ok     114.13 ms
Particles: 4096 | sizeof(ParticleAoS)=40 bytes
AoS checksum=50738.3 | SoA checksum=50738.3
Both layouts timed cleanly: aos_ok=true soa_ok=true | arena=294912 bytes
```

## Where to Go Next

You now know the entire Tinoc `beta-v1.0-p1` language, standard library, allocator model, tooling, and C interop! Keep these four quick-reference appendices bookmarked as you build your own projects:

- **[Appendix A: Complete Language Reference](/chapters/appendix-a-language-reference/)** — all 28 keywords, operators, 39 `@` builtins, and 6 `#` directives.
- **[Appendix B: Standard Library Reference](/chapters/appendix-b-stdlib-reference/)** — every `std` module, collection, allocator, and error enum.
- **[Appendix C: CLI, `tinoc.tncc`, and Build Reference](/chapters/appendix-c-cli-and-tncc-reference/)** — every command, flag, backend rule, and manifest field.
- **[Appendix D: Coming from C, C++, Go, or Rust](/chapters/appendix-d-coming-from-other-languages/)** — side-by-side translation table and top gotchas.

If you find a compiler bug, want to suggest a `p2`/`p3` feature, or want to contribute to the standard library, visit the official repository at `https://github.com/tinoc-lang/tinoc_compiler.git`.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `code/ch35/01_data_driven_soa.tnc` with `--fast` (`tinoc run --fast code/ch35/01_data_driven_soa.tnc`) and print `aos_us` and `soa_us` directly.
2. Increase `N` from `4096` to `65536` (and bump the arena to `mem.mb(16)`) and compare the timing difference between AoS and SoA across 100 simulation steps.
3. Add a `cold_name: [64]u8` field to `ParticleAoS` and check `@size_of(ParticleAoS)` — notice how SoA physics stays untouched while AoS grows a lot!
4. Add a `step_count` parameter to `step_soa` and verify both checksums remain identical with `std.testing.expect_approx`.

**Practice**

5. Write a `ParticlesSoA.init_in(alloc: mem.Allocator, count: usize): ParticlesSoA` Associated Procedure so any allocator can back the SoA table.
6. Add a `reset_velocities(p: &mut ParticlesSoA, vx: f64, vy: f64)` procedure using `slice.fill`.
7. Use `std.rand.Rng.seed(42)` to initialize particle velocities with random values in `-5.0..5.0`.
8. Wrap the SoA allocation in a `TrackingAllocator` (using `mem.heap_allocator()` instead of `Arena`) and write a matching `ParticlesSoA.deinit(alloc: mem.Allocator)` that frees all four slices with zero leaks.

**Build It**

9. Build a tiny **Entity Table** (`EntitiesSoA`) with `id: []mut u32`, `hp: []mut i32`, `alive: []mut bool`, and a `damage_all(e: &mut EntitiesSoA, dmg: i32): usize` procedure that returns how many entities are still alive.
10. Benchmark `HashMap(u64, u64)` vs. a sorted `Vec(u64)` + `slice.binary_search` on 10,000 keys using `time.Stopwatch`.
11. Pick one real utility you use daily (a file renamer, CSV filter, or markdown link checker) and scaffold it with `tinoc new`.

**Challenge**

12. Write a generic `SoAPair($A, $B)` struct holding `first: []mut $A; second: []mut $B; len: usize;` backed by a `mem.Allocator`, with `init_in`, `set`, and `deinit`.
13. Combine `std.fs`, `std.mem.Arena`, `std.collections.HashMap`, and `extern <math.h>` into a mini benchmark suite that writes a Markdown performance report comparing `--debug`, `--release`, and `--fast`.

</div>
</aside>
{% endraw %}
