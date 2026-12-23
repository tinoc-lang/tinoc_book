+++
title = "22. Comptime, Variadics, and Reflection"
description = "Branch at compile time with when, constrain generics with where clauses, accept variadic packs (...$Args), and inspect structs with @fields_of."
weight = 22

[extra]
part = 5
part_label = "Part V · Generics, Comptime & Allocators"
short_label = "22. Comptime, Variadics, and Reflection"
+++
{% raw %}
# Chapter 22: Comptime, Variadics, and Reflection

In [Chapter 21](/chapters/21-generic-procedures-and-types/), our generic procedures worked the same way for every type. Sometimes, though, you want a generic procedure to:

1. **Reject invalid types clearly at the call site** (instead of printing a confusing error deep inside the body).
2. **Choose different code depending on the type** (for example, hashing an integer differently from hashing a `str`).
3. **Accept any number of arguments of different types** (just like `io.println` does!).
4. **Inspect every field of any struct** automatically without writing repetitive code by hand.

Tinoc handles all four at **compile time** with zero runtime cost.

## `where` Constraints and `when` Compile-Time Branching

### Reusable Concepts (`const`) and `where`

In Tinoc, a generic constraint is just a **generic compile-time `const` boolean** combined with a `where` clause:

```tinoc
const Numeric($T): bool = @is_int($T) or @is_float($T);

proc double_num(val: $T): $T
    where Numeric($T)
{
    return val + val;
}
```

Tinoc gives you a full set of compile-time type checks and inspection builtins:

| Builtin | What it checks or returns |
| :--- | :--- |
| `@is_int($T)`, `@is_signed($T)`, `@is_unsigned($T)` | Integer family and signedness |
| `@is_float($T)`, `@is_bool($T)` | Floating-point (`f32`/`f64`) and `bool` |
| `@is_pointer($T)`, `@is_ref($T)` | Raw/multi pointer (`*T`, `[*]T`) vs. reference (`&T`) |
| `@is_slice($T)`, `@is_array($T)` | Slice (`[]T`) vs. fixed-size array (`[N]T`) |
| `@is_struct($T)`, `@is_union($T)`, `@is_enum($T)` | Aggregate and enum kinds |
| `@has_field($T, "name")`, `@type_name($T)` | Field existence check and human-readable type name |
| `@enum_name(val)` | Variant name (`str`) of an `enum` value at runtime |
| `@has_feature("name")` | `true` if feature `name` is enabled via `tinoc.tncc`, `--features`, or `build.tnc` |
| `@build_profile()` | Active build profile name (`"debug"`, `"release"`, `"fast"`, `"small"`, or custom) |
| `@target_os()`, `@target_arch()` | Target OS (`"linux"`, `"wasi"`, etc.) and CPU arch (`"x86_64"`, `"aarch64"`, etc.) |
| `@target_pointer_width()`, `@target_endian()` | Target pointer width (`64` or `32`) and byte order (`"little"` or `"big"`) |

You can attach `where` clauses to `proc`, and also to generic `struct`, `enum`, `union`, and `type` declarations, and combine multiple conditions with commas (`where Numeric($T), @size_of($T) >= 4`).

### Compile-Time `when` / `else when` / `else`

Unlike a runtime `if`, **`when`** runs at compile time. Best of all, **untaken `when` branches are not type-checked**—so you can safely access `val.len` inside `when $T == str` without breaking calls that pass `i32`! And if an unsupported type arrives, `@compile_error("...")` stops compilation with your custom message.

**Listing 22.1: `where` Concepts, `when` Branching, and `@type_name` (`code/ch22/01_when_and_where.tnc`)**

```tinoc
import std.io;

// Reusable compile-time concept (generic const boolean)
const Numeric($T): bool = @is_int($T) or @is_float($T);

// Call-site `where` constraint checked before body instantiation
proc double_num(val: $T): $T
    where Numeric($T)
{
    return val + val;
}

// Compile-time branching with `when` — untaken branches are not type-checked
proc describe_type(val: $T): void {
    io.print(@type_name($T), " -> ");
    when @is_int($T) {
        io.println("integer (", @size_of($T), " bytes), value = ", val);
    } else when @is_float($T) {
        io.println("float (", @size_of($T), " bytes), value = ", val);
    } else when $T == str {
        io.println("string (len = ", val.len, "), value = \"", val, "\"");
    } else {
        @compile_error("describe_type only supports ints, floats, and str");
    }
}

proc main(): i32 {
    io.println("double_num(21)  = ", double_num(21));
    io.println("double_num(2.5) = ", double_num(2.5));

    describe_type(@cast(i32, 42));
    describe_type(@cast(f64, 3.14));
    describe_type("Tinoc");
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch22/01_when_and_where.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.40 ms  lex · parse · sema · codegen
  ├─ cc       2.15 ms  <jit>
  ╰─ ok      11.55 ms
double_num(21)  = 42
double_num(2.5) = 5
i32 -> integer (4 bytes), value = 42
f64 -> float (8 bytes), value = 3.14
str -> string (len = 5), value = "Tinoc"
```

## Variadic Generic Packs (`...$Args`) and Struct Reflection

### Type-Safe Variadic Packs

Have you wondered how `io.println("a=", 1, ", b=", true)` works without C's unsafe `va_list`? It uses a **variadic generic pack** (`args: ...$Args`) unrolled at compile time with **`when for args -> arg`**:

```tinoc
proc print_tagged(args: ...$Args): void {
    mut idx: usize = 0;
    when for args -> arg {
        print_one(idx, arg);
        idx += 1;
    }
}
```

A variadic pack also supports **`args.len`** (the compile-time argument count), **pack forwarding** with `...args` to pass the pack straight into another variadic procedure (such as `io.println(...args)`), and an optional index capture in `when for args -> arg, idx`.

### Zero-Cost Struct Reflection (`@fields_of` & `@field`)

You can also loop over every field of **any** struct at compile time using **`when for @fields_of($T) -> f`** (or `-> f, idx`) and read each field by name with **`@field(val.&, f.name)`**! Each compile-time field descriptor exposes `f.name` (`str`), `f.index` (`usize`), and `f.is_pub` (`bool`). That lets you write one generic `dump_struct`, serializer, or deep-equality checker that works automatically for every struct in your project.

**Listing 22.2: Variadic Packs and Compile-Time Reflection (`code/ch22/02_variadics_and_reflection.tnc`)**

```tinoc
import std.io;

struct User {
    id: u32;
    name: str;
    active: bool;
}

proc print_one(idx: usize, val: $T): void {
    io.println("  arg[", idx, "] (", @type_name($T), ") = ", val);
}

// Type-safe variadic generic pack (zero runtime varargs overhead)
proc print_tagged(args: ...$Args): void {
    mut idx: usize = 0;
    when for args -> arg {
        print_one(idx, arg);
        idx += 1;
    }
}

// Zero-cost compile-time struct reflection
proc dump_struct(val: &$T): void {
    io.println(@type_name($T), " {");
    when @is_struct($T) {
        when for @fields_of($T) -> f {
            io.println("  .", f.name, " = ", @field(val.&, f.name));
        }
    }
    io.println("}");
}

proc main(): i32 {
    io.println("Variadic pack:");
    print_tagged(10, "hello", true, 3.5);

    let u = User { .id = 7, .name = "Dev", .active = true };
    io.println("Struct reflection:");
    dump_struct(&u);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch22/02_variadics_and_reflection.tnc
  ╭─[ debug · builtin ]
  ├─ front   10.20 ms  lex · parse · sema · codegen
  ├─ cc       2.35 ms  <jit>
  ╰─ ok      12.55 ms
Variadic pack:
  arg[0] (i32) = 10
  arg[1] (str) = hello
  arg[2] (bool) = true
  arg[3] (f64) = 3.5
Struct reflection:
User {
  .id = 7
  .name = Dev
  .active = true
}
```

## Common Compile-Time Mistake: Violating a `where` Clause

Look how clean and readable Tinoc's error message is when a caller violates a `where` constraint—it points straight to the failed call site and the exact constraint!

**Listing 22.3: Intentionally Failing — `where` Constraint Violation (`code/ch22/fail_01_where_violation.tnc`)**

```tinoc
import std.io;

const Numeric($T): bool = @is_int($T) or @is_float($T);

proc double_num(val: $T): $T
    where Numeric($T)
{
    return val + val;
}

proc main(): i32 {
    // Compile error: str does not satisfy `where Numeric($T)`
    io.println(double_num("nope"));
    return 0;
}
```

Compiler error:

```text
error[SEMA]: generic 'where' constraint 'Numeric($T)' not satisfied
   ╭─[ code/ch22/fail_01_where_violation.tnc:13:16 ]
   │
 5 │ proc double_num(val: $T): $T
 6 │     where Numeric($T)
   │           ─────┬─────
   │                ╰── failed 'where' constraint declared here
...
13 │     io.println(double_num("nope"));
   │                ^^^^^^^^^^^^^^^^^^ constraint failed for this call
   ╰─
```

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Define `const SmallType($T): bool = @size_of($T) <= 8;` and a procedure `check_small(val: $T): void where SmallType($T)`.
2. Write `type_report($T): void` that prints `@type_name($T)`, `@size_of($T)`, and `@align_of($T)`.
3. Write a variadic `count_args(args: ...$Args): usize` that counts how many arguments were passed using `when for args -> _`.
4. Call `dump_struct` from Listing 22.2 on a brand-new `struct Point { x: f64; y: f64; }` without modifying `dump_struct` at all!

**Practice**

5. Write `abs_val(x: $T): $T where Numeric($T)` that returns `-x` if `x < @cast($T, 0)` else `x`.
6. Write `is_zero(val: $T): bool` using `when @is_int($T)`, `else when @is_float($T)`, and `else when $T == str` (checking `val.len == 0`).
7. Write a variadic `sum_f64(args: ...$Args): f64` that casts each argument to `f64` and returns their sum.
8. Use `@has_field($T, "id")` inside a `when` block to print `val.id` if a struct has an `id` field, or `"(no id)"` otherwise.

**Build It**

9. **Generic Struct Field Counter:** Write `field_count($T): usize` using `when for @fields_of($T) -> _` and test it on 3 different structs.
10. **Variadic Logger with Prefix:** Write `log_line(tag: str, args: ...$Args): void` that prints `[TAG] ` followed by every argument separated by spaces.
11. **Compile-Time Safe Cast Helper:** Write `to_u64(x: $T): u64 where @is_int($T)` that rejects floats and strings at compile time.

**Challenge**

12. **Generic Deep Equality:** Write `struct_eq(a: &$T, b: &$T): bool` using `when @is_struct($T)` and `when for @fields_of($T) -> f` to compare all fields recursively!
13. **CSV Row Printer for Any Struct:** Write `print_csv_row(val: &$T): void` that prints a struct's field values separated by commas using `@fields_of($T)` and `@field`.

</div>
</aside>
{% endraw %}
