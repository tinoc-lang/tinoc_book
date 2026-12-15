+++
title = "15. Enums, Unions, and Type Aliases"
description = "Model fixed sets of states with enums, share memory safely with tagged unions, and name domain types with type aliases."
weight = 15

[extra]
part = 3
part_label = "Part III · Compound Data & Text"
short_label = "15. Enums, Unions, and Type Aliases"
+++
{% raw %}
# Chapter 15: Enums, Unions, and Type Aliases

A `struct` holds **all** of its fields at the same time (an `x` **and** a `y`). Sometimes, though, a value can only be **one** choice out of a known list—like a task status (`Pending`, `Running`, `Done`, or `Failed`), or a packet payload that is either an integer **or** a float.

That is where **enums**, **unions**, and **type aliases** shine.

## Enums: Fixed Sets of Named Choices

An `enum` lists every valid variant by name. You can also specify the exact integer backing type after a colon (`: u8`, `: i32`, etc.) so you control its exact size in memory.

- By default, the first variant is `0`, the next is `1`, and so on.
- You can set an explicit value (`Done = 10`), and the next variant automatically continues from there (`Failed` becomes `11`).
- Anywhere Tinoc already knows the enum type—assignments, return statements, or `switch` arms—you can use short **contextual `.Variant` syntax** (`.Running`) instead of repeating `Status.Running`.
- Built-in `@enum_name(val)` returns the variant's name as a `str` at runtime—handy for logging and debugging!

**Listing 15.1: Enums, Contextual Variants, `switch`, and `@enum_name` (`code/ch15/01_enums_and_switch.tnc`)**

```tinoc
import std.io;

enum Status : u8 {
    Pending,
    Running,
    Done = 10,
    Failed     // Automatically gets 11
}

proc describe(s: Status): str {
    switch s {
        .Pending => return "waiting to start";
        .Running => return "working right now";
        .Done    => return "finished cleanly";
        .Failed  => return "stopped with an error";
    }
    return "unknown";
}

proc main(): i32 {
    let cur: Status = .Running;
    let err: Status = .Failed;

    io.println("sizeof(Status) = ", @size_of(Status), " byte");
    io.println("cur = ", @enum_name(cur), " (", @cast(u8, cur), "): ", describe(cur));
    io.println("err = ", @enum_name(err), " (", @cast(u8, err), "): ", describe(err));
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch15/01_enums_and_switch.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.05 ms  lex · parse · sema · codegen
  ├─ cc       2.15 ms  <jit>
  ╰─ ok      11.20 ms
sizeof(Status) = 1 byte
cur = Running (1): working right now
err = Failed (11): stopped with an error
```

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

You can also define **error enums** with `enum MyErr : error { ... }` for Tinoc's error-handling system. We will use those extensively in [Chapter 18](/chapters/18-option-missing-values/) and [Chapter 19](/chapters/19-error-unions-try-and-catch/).

</div>
</aside>

## Type Aliases and Raw Unions

### Type Aliases (`type`)

A `type` alias creates a clear, readable name for an existing type:

```tinoc
type Millis = u64;
type Byte = u8;
```

Aliases do not add any runtime cost—`Millis` is `u64` in memory—but they make procedure signatures much easier to understand (`wait(delay: Millis)` beats `wait(delay: u64)`). You can also write generic type aliases once we cover generics in [Chapter 21](/chapters/21-generic-procedures-and-types/).

### Raw Unions (`union`) and Tagged Unions

In a `struct`, fields sit one after another in memory. In a **`union`**, all fields **overlap at the exact same memory address**. The size of a `union` is just the size of its largest field.

Raw unions are useful for two things:

1. **Bit-level inspection and C interop** (for example, viewing the same 4 bytes as an `f32`, a `u32`, or `[4]u8`).
2. **Building a safe Tagged Union:** Pair an `enum` tag with a `union` payload inside a `struct`, wrap construction in Associated Procedures, and always `switch` on the tag before reading the payload.

**Listing 15.2: Type Aliases, Raw Unions, and Tagged Unions (`code/ch15/02_unions_and_tagged.tnc`)**

```tinoc
import std.io;

// Type aliases give domain meaning to existing types
type Millis = u64;
type Byte = u8;

// Raw C-ABI union: all fields share the exact same memory bytes
union RawBits {
    as_u32: u32;
    as_f32: f32;
    bytes: [4]Byte;
}

// Safe tagged union pattern: enum tag + raw union inside a struct
enum ValueKind : u8 {
    Int,
    Float,
    Flag
}

union ValueData {
    i: i64;
    f: f64;
    b: bool;
}

struct Value {
    kind: ValueKind;
    data: ValueData;
}

proc Value.from_int(n: i64): Value {
    mut v: Value = .{ .kind = .Int };
    v.data.i = n;
    return v;
}

proc Value.from_float(x: f64): Value {
    mut v: Value = .{ .kind = .Float };
    v.data.f = x;
    return v;
}

proc (v: Value) print_val(): void {
    switch v.kind {
        .Int   => io.println("Int(", v.data.i, ")");
        .Float => io.println("Float(", v.data.f, ")");
        .Flag  => io.println("Flag(", v.data.b, ")");
    }
}

proc main(): i32 {
    let timeout: Millis = 500;
    io.println("timeout = ", timeout, " ms");

    // Inspect raw bits of 1.0f32 (IEEE 754: 0x3F800000 = 1065353216)
    mut bits: RawBits = .{};
    bits.as_f32 = 1.0;
    io.println("sizeof(RawBits) = ", @size_of(RawBits), " bytes");
    io.println("1.0f32 as u32   = ", bits.as_u32);

    // Safe tagged union usage
    let v1 = Value.from_int(42);
    let v2 = Value.from_float(3.5);
    v1.print_val();
    v2.print_val();
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch15/02_unions_and_tagged.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.65 ms  lex · parse · sema · codegen
  ├─ cc       2.25 ms  <jit>
  ╰─ ok      11.90 ms
timeout = 500 ms
sizeof(RawBits) = 4 bytes
1.0f32 as u32   = 1065353216
Int(42)
Float(3.5)
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

Reading the wrong field of a raw `union` gives garbage bytes because the compiler cannot check which field you wrote last. Whenever a union represents "one of several possible types," always wrap it in a tagged `struct` with an `enum` tag—just like `Value` above!

</div>
</aside>

## Common Compile-Time Mistake: Mixing Raw Integers with Enums

Even though an enum is stored as an integer under the hood, Tinoc treats it as its own distinct type. You cannot accidentally assign a raw number like `1` into a `Color` without an explicit `@cast`.

**Listing 15.3: Intentionally Failing — Assigning an Integer to an Enum (`code/ch15/fail_01_enum_int_assign.tnc`)**

```tinoc
import std.io;

enum Color : u8 {
    Red,
    Green,
    Blue
}

proc main(): i32 {
    // Compile error: cannot assign raw integer directly to Color without cast
    let c: Color = 1;
    io.println(@cast(u8, c));
    return 0;
}
```

Compiler error:

```text
error[TYPE]: type mismatch in initializer
   ╭─[ code/ch15/fail_01_enum_int_assign.tnc:11:20 ]
   │
10 │     // Compile error: cannot assign raw integer directly to Color without cast
11 │     let c: Color = 1;
   │     ─────┬──────   ^ has type 'i32', expected 'Color'
   │          ╰── variable declared here
   │
   ├─ found:    i32
   ╰─ expected: Color
```

With Part III complete, you can now model almost any real-world data with arrays, slices, strings, structs, enums, and unions. In **Part IV** ([Chapter 16](/chapters/16-references-and-raw-pointers/)), we go under the hood into **Pointers, Safety, and Error Handling**—starting with raw pointers and references!

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Define `enum Direction : u8 { North, East, South, West }` and print `@size_of(Direction)` and `@enum_name(.South)`.
2. Write a `switch` on `Direction` that returns the opposite direction (`.North` -> `.South`, etc.).
3. Create `enum HttpStatus : u16` with `Ok = 200`, `NotFound = 404`, and `ServerError = 500`, and print their numeric values with `@cast(u16, ...)`.
4. Define `type Seconds = f64;` and `type Meters = f64;`, then write `speed(dist: Meters, time: Seconds): f64`.

**Practice**

5. Add a `Value.from_flag(b: bool): Value` Associated Procedure to Listing 15.2 and test it in `main`.
6. Write a Receiver Procedure `(s: Status) is_finished(): bool` on `Status` from Listing 15.1 that returns `true` for `.Done` or `.Failed`.
7. Use `RawBits` from Listing 15.2 to inspect all 4 individual bytes (`bits.bytes[0]`..`bits.bytes[3]`) of `0x12345678`—is your CPU little-endian or big-endian?
8. Add a `union Big { a: u8; b: [16]u8; c: f64; }` and verify with `@size_of(Big)` that its size equals its largest field (`16` bytes).

**Build It**

9. **Traffic Light State Machine:** Create `enum Light : u8 { Red, Yellow, Green }` with a Receiver Procedure `(l: Light) next(): Light` and simulate 6 light transitions in a loop, printing `@enum_name` each step.
10. **Tagged Shape Area:** Build a tagged union `Shape` supporting `Circle` (radius `f64`) and `Rect` (`w: f64`, `h: f64`). Add `Shape.circle(r)`, `Shape.rect(w, h)`, and `(s: Shape) area(): f64`.
11. **Simple Token List:** Create `enum TokenKind : u8 { Number, Plus, Minus, Eof }` and `struct Token { kind: TokenKind; value: i64; }`. Put 4 tokens in an array and print each one using `@enum_name`.

**Challenge**

12. **Tagged JSON-Like Value Equality:** Extend `Value` from Listing 15.2 with `(a: Value) equals(b: Value): bool` that returns `false` if their `kind` tags differ, and compares the active union field when their tags match.
13. **Mini Command Evaluator:** Build a tagged union `Cmd` with variants `Add` (two `i32`s), `Sub` (two `i32`s), and `Neg` (one `i32`). Write `(c: Cmd) eval(): i32` and run an array of 5 commands.

</div>
</aside>
{% endraw %}
