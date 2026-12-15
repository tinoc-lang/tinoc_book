+++
title = "14. Structs and Data Layout"
description = "Group related fields into custom structs, attach Associated and Receiver Procedures, and optimize memory padding and alignment."
weight = 14

[extra]
part = 3
part_label = "Part III · Compound Data & Text"
short_label = "14. Structs and Data Layout"
+++
{% raw %}
# Chapter 14: Structs and Data Layout

Arrays hold many values of the **same** type. A **struct** groups values of **different** types under one name—like a `Vec2` with `x` and `y`, a `Rect` with an origin and dimensions, or a `User` with an ID and name.

We briefly previewed structs in [Chapter 10](/chapters/10-methods-and-fn-pointers/) to introduce **Associated Procedures** and **Receiver Procedures**. Now let's look at everything structs can do, including how Tinoc lays them out in memory.

## Defining and Constructing Structs

Each field inside a `struct` ends with a semicolon (`;`). When you create a struct value, Tinoc requires **named field initializers** (`.field = value`) so you never accidentally swap two arguments of the same type.

Tinoc gives you four clean ways to construct a struct:

- **Explicit type name:** `let a = Vec2 { .x = 3.0, .y = 4.0 };`
- **Contextual literal (type known from variable or return type):** `return .{ .x = x, .y = y };`
- **Partial zero-init:** `mut b: Vec2 = .{ .x = 5.0 };` — any field you omit is automatically set to zero (`0`, `0.0`, `false`, empty slice).
- **Full zero-init:** `let empty: Rect = .{};` — every field (including nested structs!) starts at zero.

**Listing 14.1: Struct Literals, Nesting, and Associated/Receiver Procedures (`code/ch14/01_structs_basics.tnc`)**

```tinoc
import std.io;

struct Vec2 {
    x: f64;
    y: f64;
}

// Associated procedure (constructor)
proc Vec2.new(x: f64, y: f64): Vec2 {
    return .{ .x = x, .y = y };
}

// Read-only value receiver procedure
proc (v: Vec2) length_sq(): f64 {
    return v.x * v.x + v.y * v.y;
}

// Mutable reference receiver procedure
proc (v: &mut Vec2) scale(factor: f64): void {
    v.&.x *= factor;
    v.&.y *= factor;
}

struct Rect {
    origin: Vec2;
    width: f64;
    height: f64;
}

proc (r: Rect) area(): f64 {
    return r.width * r.height;
}

proc main(): i32 {
    // Named struct literal
    let a = Vec2 { .x = 3.0, .y = 4.0 };
    io.println("a.length_sq() = ", a.length_sq());

    // Partial zero-init: y defaults to 0.0
    mut b: Vec2 = .{ .x = 5.0 };
    io.println("b before scale = (", b.x, ", ", b.y, ")");
    b.scale(2.0);
    io.println("b after scale  = (", b.x, ", ", b.y, ")");

    // Nested struct using Associated Procedure
    let box = Rect {
        .origin = Vec2.new(1.0, 2.0),
        .width = 10.0,
        .height = 4.5
    };
    io.println("box area = ", box.area());

    // Full zero-init
    let empty: Rect = .{};
    io.println("empty width = ", empty.width, ", origin.x = ", empty.origin.x);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch14/01_structs_basics.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.40 ms  lex · parse · sema · codegen
  ├─ cc       2.20 ms  <jit>
  ╰─ ok      11.60 ms
a.length_sq() = 25
b before scale = (5, 0)
b after scale  = (10, 0)
box area = 45
empty width = 0, origin.x = 0
```

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

**Field Visibility:** Inside a module, all fields are accessible. Across modules ([Chapter 26](/chapters/26-modules-and-imports/)), fields are private by default unless marked `pub` (public everywhere) or `pkg` (visible inside the same package).

</div>
</aside>

## Data Layout, Padding, and `#align`

Because Tinoc is a systems language, it never secretly reorders your struct fields. Fields sit in memory in the **exact order you write them**—matching C's ABI layout.

Why does field order matter? Because CPUs prefer reading an 8-byte `i64` from a memory address that is a multiple of 8 (its **alignment**). To keep every field aligned, the compiler inserts unused **padding bytes** between fields and at the end of the struct.

Compare `Loose` and `Tight`:

- `Loose` (`u8`, `i64`, `u8`): 1 byte + **7 padding** + 8 bytes + 1 byte + **7 tail padding** = **24 bytes**.
- `Tight` (`i64`, `u8`, `u8`): 8 bytes + 1 byte + 1 byte + **6 tail padding** = **16 bytes**.

Simply ordering fields from **largest alignment to smallest alignment** cuts 8 bytes off every single instance—which saves 8 megabytes if you store a million of them!

You can also force a stricter alignment (for example 16 bytes for SIMD vectors or 64 bytes for CPU cache lines) by placing `#align N` right above the `struct` declaration.

**Listing 14.2: Padding, Field Order, and `#align` (`code/ch14/02_layout_and_align.tnc`)**

```tinoc
import std.io;

// Poor field order: 7 bytes padding after a, 7 bytes padding after c
struct Loose {
    a: u8;
    b: i64;
    c: u8;
}

// Reordered largest-to-smallest: saves 8 bytes per struct!
struct Tight {
    b: i64;
    a: u8;
    c: u8;
}

// Explicit 16-byte alignment (useful for SIMD or cache-line rules)
#align 16
struct AlignedVec {
    x: f32;
    y: f32;
    z: f32;
    w: f32;
}

proc main(): i32 {
    io.println("Loose:      size = ", @size_of(Loose), " bytes, align = ", @align_of(Loose));
    io.println("Tight:      size = ", @size_of(Tight), " bytes, align = ", @align_of(Tight));
    io.println("AlignedVec: size = ", @size_of(AlignedVec), " bytes, align = ", @align_of(AlignedVec));
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch14/02_layout_and_align.tnc
  ╭─[ debug · builtin ]
  ├─ front    8.95 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.05 ms
Loose:      size = 24 bytes, align = 8
Tight:      size = 16 bytes, align = 8
AlignedVec: size = 16 bytes, align = 16
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Want to pass Tinoc structs straight to C libraries? Because Tinoc preserves your exact field order and C alignment rules, structs map directly to C `struct` layouts (we cover C interop and `#c_struct` in [Chapter 30](/chapters/30-c-interop-and-native-libs/)).

</div>
</aside>

## Common Compile-Time Mistake: Unknown Field Name

If you mistype a field name in a struct literal, Tinoc catches it immediately at compile time.

**Listing 14.3: Intentionally Failing — Unknown Field (`code/ch14/fail_01_unknown_field.tnc`)**

```tinoc
import std.io;

struct Point {
    x: i32;
    y: i32;
}

proc main(): i32 {
    // Compile error: Point has no field named 'z'
    let p = Point { .x = 1, .y = 2, .z = 3 };
    io.println(p.x);
    return 0;
}
```

Compiler error:

```text
error[TYPE]: unknown field 'z' in struct 'Point'
   ╭─[ code/ch14/fail_01_unknown_field.tnc:10:37 ]
   │
 9 │     // Compile error: Point has no field named 'z'
10 │     let p = Point { .x = 1, .y = 2, .z = 3 };
   │                                     ^^^^^^ no such field on struct
11 │     io.println(p.x);
   ╰─
```

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Define a `Book` struct with `title: str`, `pages: u32`, and `price: f64`. Construct one with a named literal and print all three fields.
2. Create a zero-initialized `Book` using `.{}` and print its `pages` and `price`.
3. Add an Associated Procedure `Book.short(title: str): Book` that sets `pages = 100` and `price = 9.99`.
4. Add a read-only Receiver Procedure `(b: &Book) is_long(): bool` that returns `true` if `pages > 300`.

**Practice**

5. Add a Receiver Procedure `(v: Vec2) dot(other: Vec2): f64` that computes the dot product `v.x * other.x + v.y * other.y`.
6. Add a mutable Receiver Procedure `(r: &mut Rect) grow(dw: f64, dh: f64): void` that increases `width` and `height`.
7. Create a struct with fields `a: u16; b: u64; c: u8; d: u32;` and print `@size_of`. Then reorder the fields from largest to smallest and print `@size_of` again—how many bytes did you save?
8. Define a `#align 64` struct `CacheLine` holding `[16]u32` and verify `@size_of(CacheLine) == 64` and `@align_of(CacheLine) == 64`.

**Build It**

9. **2D Bounding Box:** Add a Receiver Procedure `(r: Rect) contains(p: Vec2): bool` that returns `true` if point `p` lies inside rectangle `r`.
10. **Temperature Converter:** Create a `Temp` struct storing `celsius: f64`, with Associated Procedures `Temp.from_c(c)` and `Temp.from_f(f)`, plus Receiver Procedures `to_f()` and `to_k()`.
11. **Array of Structs:** Store `[4]Rect` in an array, write a procedure `largest_area(rects: []Rect): f64`, and print the largest area.

**Challenge**

12. **Rational Number:** Define `struct Rat { num: i64; den: i64; }` with an Associated Procedure `Rat.new(n, d)` and Receiver Procedures `add(other: Rat): Rat` and `mul(other: Rat): Rat`.
13. **Packet Header Audit:** Design a `PacketHeader` struct with fields for `version: u8`, `flags: u8`, `port: u16`, `seq: u32`, and `timestamp: u64` such that `@size_of(PacketHeader)` is **exactly 16 bytes** with zero wasted padding.

</div>
</aside>
{% endraw %}
