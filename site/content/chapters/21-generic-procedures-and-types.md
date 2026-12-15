+++
title = "21. Generic Procedures and Types"
description = "Write reusable procedures, structs, unions, enums, and type aliases with $T type parameters and $N compile-time constants."
weight = 21

[extra]
part = 5
part_label = "Part V · Generics, Comptime & Allocators"
short_label = "21. Generic Procedures and Types"
+++
{% raw %}
# Chapter 21: Generic Procedures and Types

Imagine writing a `swap_i32` procedure, then copying it to write `swap_f64`, then copying it again for `swap_str`. The logic is 100% identical—only the type changes!

**Generics** let you write a procedure or data type **once** with placeholder type parameters like `$T`, and let the Tinoc compiler generate fast, specialized machine code for every concrete type you actually use.

## How Tinoc Generics Work (`$T` and `$N`)

Tinoc keeps generic syntax remarkably clean:

- **`$Name` is always a compile-time generic parameter.** There are no angle brackets (`<T>`) and no turbofish (`::<T>`).
- **Bare `$T`** is a **type parameter** (like `i32`, `f64`, or `User`).
- **`$N: Type`** (with a `: Type` annotation) is a **compile-time constant parameter** (like `$N: usize` for an array length).
- **Zero runtime cost:** Every unique instantiation (like `swap_vals` for `i32` vs `f64`) is **monomorphized** at compile time into its own concrete C symbol—identical in speed to hand-written code.

In a generic `proc`, you simply write `$T` or `$N` directly inside the parameter list. Tinoc infers them left-to-right from the arguments you pass! If `$T` appears twice (like `swap_vals(a: &mut $T, b: &mut $T)`), both arguments must resolve to the exact same type.

**Listing 21.1: Generic Procedures with Type and Constant Parameters (`code/ch21/01_generic_procs.tnc`)**

```tinoc
import std.io;

proc identity(val: $T): $T {
    return val;
}

// Repeated $T enforces that both arguments have the exact same type
proc swap_vals(a: &mut $T, b: &mut $T): void {
    let tmp: $T = a.&;
    a.& = b.&;
    b.& = tmp;
}

proc max_of(a: $T, b: $T): $T {
    if a > b {
        return a;
    }
    return b;
}

// Const generic $N and element type $T inferred from any fixed array
proc sum_array(arr: [$N]$T): $T {
    mut total: $T = @cast($T, 0);
    for 0..$N -> i {
        total += arr[i];
    }
    return total;
}

proc main(): i32 {
    io.println("identity(42)      = ", identity(42));
    io.println("identity(\"tinoc\") = ", identity("tinoc"));

    mut x: i32 = 10;
    mut y: i32 = 25;
    swap_vals(&mut x, &mut y);
    io.println("swapped: x=", x, ", y=", y);

    io.println("max_of(3.5, 9.2)  = ", max_of(3.5, 9.2));

    let a3: [3]i32 = [10, 20, 30];
    let a5: [5]f64 = [1.5, 2.5, 3.0, 4.0, 5.0];
    io.println("sum [3]i32 = ", sum_array(a3));
    io.println("sum [5]f64 = ", sum_array(a5));
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch21/01_generic_procs.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.90 ms  lex · parse · sema · codegen
  ├─ cc       2.30 ms  <jit>
  ╰─ ok      12.20 ms
identity(42)      = 42
identity("tinoc") = tinoc
swapped: x=25, y=10
max_of(3.5, 9.2)  = 9.2
sum [3]i32 = 60
sum [5]f64 = 16
```

Notice `@cast($T, 0)` inside `sum_array`: because `0` is an `i32` literal, casting it to `$T` makes `sum_array` work cleanly for both integer arrays (`[3]i32`) and floating-point arrays (`[5]f64`).

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

**Explicit Type Parameters (No Turbofish Needed):** When a generic procedure cannot infer `$T` from its value arguments (for example, `alloc.alloc_one(Player)` in [Chapter 23](/chapters/23-stack-heap-and-allocators/)), Tinoc simply puts a bare `$T` right in the parameter list (`proc alloc_one($T): *mut $T`), so callers pass the type name like a normal argument!

</div>
</aside>

## Generic Structs, Type Aliases, and Associated/Receiver Procedures

For `struct`, `union`, `enum`, and `type` aliases, put generic parameters in parentheses right after the name:

- `struct Pair($A, $B) { ... }`
- `type SamePair($T) = Pair($T, $T);`
- `struct FixedStack($T, $N: usize) { data: [$N]$T; count: usize; }`
- **Default generic parameters:** You can supply defaults for trailing type or constant parameters, such as `struct Buffer($T = u8, $N: usize = 64) { data: [$N]$T; }`, so callers can write `Buffer()` or `Buffer(i32)` without repeating every argument.
- **Generic `enum` and `union`:** `enum` and `union` declarations accept the same `($T, ...)` parameter list (for example, `union RawValue($A, $B)`).
- **Explicit const-generic parameters in procedures:** Just like bare `$T`, a procedure can take `$N: usize` directly as a parameter (`proc fill_array($T, $N: usize, val: $T): [$N]$T`) when `$N` cannot be inferred from an array argument.

You can attach both **Associated Procedures** (`proc FixedStack($T, $N: usize).init()`) and **Receiver Procedures** (`proc (s: &mut FixedStack($T, $N)) push(val: $T)`) to generic structs, just like ordinary structs from [Chapter 10](/chapters/10-methods-and-fn-pointers/) and [Chapter 14](/chapters/14-structs-and-data-layout/).

**Listing 21.2: Generic Structs, Aliases, and `FixedStack` (`code/ch21/02_generic_structs.tnc`)**

```tinoc
import std.io;
import std.option.*;

struct Pair($A, $B) {
    first: $A;
    second: $B;
}

// Generic type alias
type SamePair($T) = Pair($T, $T);

// Fixed-capacity stack parameterized by element type $T and capacity $N
struct FixedStack($T, $N: usize) {
    data: [$N]$T;
    count: usize;
}

proc FixedStack($T, $N: usize).init(): FixedStack($T, $N) {
    return .{};
}

proc (s: &mut FixedStack($T, $N)) push(val: $T): bool {
    if s.&.count >= $N {
        return false;
    }
    s.&.data[s.&.count] = val;
    s.&.count += 1;
    return true;
}

proc (s: &mut FixedStack($T, $N)) pop(): Option($T) {
    if s.&.count == 0 {
        return Option($T).none();
    }
    s.&.count -= 1;
    return Option($T).some(s.&.data[s.&.count]);
}

proc main(): i32 {
    let user = Pair(str, i32) { .first = "Asha", .second = 29 };
    let coords: SamePair(f64) = .{ .first = 23.02, .second = 72.57 };
    io.println("user: ", user.first, " (", user.second, ")");
    io.println("coords: ", coords.first, ", ", coords.second);

    mut st = FixedStack(i32, 4).init();
    st.push(10);
    st.push(20);
    st.push(30);

    io.println("pop 1: ", st.pop().unwrap_or(-1));
    io.println("pop 2: ", st.pop().unwrap_or(-1));
    io.println("remaining count: ", st.count);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch21/02_generic_structs.tnc
  ╭─[ debug · builtin ]
  ├─ front   12.60 ms  lex · parse · sema · codegen
  ├─ cc       2.55 ms  <jit>
  ╰─ ok      15.15 ms
user: Asha (29)
coords: 23.02, 72.57
pop 1: 30
pop 2: 20
remaining count: 1
```

## Common Compile-Time Mistake: Conflicting Generic Bindings

When the same `$T` appears in two parameters, Tinoc binds `$T` from the first argument and checks that every later `$T` matches it exactly.

**Listing 21.3: Intentionally Failing — Mismatched `$T` Arguments (`code/ch21/fail_01_mismatched_generic.tnc`)**

```tinoc
import std.io;

proc swap_vals(a: &mut $T, b: &mut $T): void {
    let tmp: $T = a.&;
    a.& = b.&;
    b.& = tmp;
}

proc main(): i32 {
    mut a: i32 = 1;
    mut b: i64 = 2;
    // Compile error: repeated $T requires both arguments to have the exact same type
    swap_vals(&mut a, &mut b);
    io.println(a, ", ", b);
    return 0;
}
```

Compiler error:

```text
error[TYPE]: conflicting types inferred for generic parameter '$T'
   ╭─[ code/ch21/fail_01_mismatched_generic.tnc:13:23 ]
   │
 3 │ proc swap_vals(a: &mut $T, b: &mut $T): void {
   │                            ────┬─────
   │                                ╰── parameter declared here
...
13 │     swap_vals(&mut a, &mut b);
   │                       ^^^^^^ type does not match earlier binding
   │
   ├─ found:    i64
   ╰─ expected: i32
```

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Write a generic procedure `min_of(a: $T, b: $T): $T` and test it with `i32` and `f64`.
2. Write `clamp(val: $T, lo: $T, hi: $T): $T` and test it on integers and floats.
3. Define `struct Box($T) { value: $T; }` with `Box($T).new(v: $T)` and `(b: &Box($T)) get(): $T`.
4. Define a generic type alias `type Grid($T, $R: usize, $C: usize) = [$R][$C]$T;` and create a `Grid(i32, 2, 3)`.

**Practice**

5. Add `(s: &FixedStack($T, $N)) peek(): Option($T)` and `is_empty(): bool` Receiver Procedures to Listing 21.2.
6. Write a generic `count_eq(xs: []$T, target: $T): usize` that counts occurrences of `target` in any slice.
7. Write a generic `fill_array($T, $N: usize, val: $T): [$N]$T` that builds and returns a fixed array filled with `val`.
8. Define `struct Range($T) { start: $T; end: $T; }` with a Receiver Procedure `(r: Range($T)) contains(x: $T): bool`.

**Build It**

9. **Generic Pair Swap:** Add `(p: Pair($A, $B)) flip(): Pair($B, $A)` to `Pair` from Listing 21.2 and verify `Pair(str, i32)` flips into `Pair(i32, str)`.
10. **Fixed-Capacity Ring Queue:** Build `struct RingQueue($T, $N: usize)` with `enqueue(val: $T): bool` and `dequeue(): Option($T)`.
11. **Generic Slice Reverse:** Write your own `rev_slice(xs: []mut $T): void` and test it on both `[]mut i32` and `[]mut str`.

**Challenge**

12. **Generic `Either($L, $R)` Tagged Union:** Combine `enum Side : u8 { Left, Right }`, `union EitherData($L, $R)`, and `struct Either($L, $R)` with `Either.left(...)`, `Either.right(...)`, and `is_left()`.
13. **Const-Generic Dot Product:** Write `dot(a: [$N]$T, b: [$N]$T): $T` that works for any fixed vector length `$N` and numeric type `$T`, testing it on `[3]f64` and `[4]i32`.

</div>
</aside>
{% endraw %}
