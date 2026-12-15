+++
title = "4. Procedures and Methods"
description = "Write procedures, pass values vs. references, attach methods to types, and use function pointers."
weight = 4

[extra]
part = 1
part_label = "Part I · Getting Started & First Programs"
short_label = "4. Procedures and Methods"
+++
{% raw %}
# Chapter 4: Procedures and Methods

Tinoc is a procedural language, so procedures (`proc`) are your main tool for breaking a program into clean pieces.

## Declaring a Procedure

```tinoc
proc name(param1: Type1, param2: Type2): ReturnType {
    return value;
}
```

If a procedure returns nothing, you can write `: void` or leave off the return type completely.

## Pass by Value vs. Pass by Reference

By default, Tinoc passes arguments **by value**. That means the procedure gets its own copy of the number or struct. Changing the copy does not change the caller's variable.

To modify the caller's variable, pass a mutable reference (`&mut T`) and dereference it with `.&`.

**Listing 4.1: Copy vs. Reference (`code/ch04/01_procs_and_params.tnc`)**

```tinoc
import std.io;

proc add_one_copy(x: i32): void {
    mut local = x;
    local += 1;
}

proc add_one_ref(x: &mut i32): void {
    x.& += 1;
}

proc main(): i32 {
    mut count: i32 = 10;

    add_one_copy(count);
    io.printlnf("after add_one_copy: {}", count);

    add_one_ref(&mut count);
    io.printlnf("after add_one_ref:  {}", count);
    return 0;
}
```

Expected output:

```text
after add_one_copy: 10
after add_one_ref:  11
```

Think of it like a house address on a piece of paper. `add_one_copy` copies the number inside the house onto a scratchpad, so the real house stays at `10`. `add_one_ref` receives the address (`&mut count`), walks to the house (`x.&`), and adds `1` right there.

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

References (`&T` and `&mut T`) are always non-null in Tinoc. We will cover raw nullable pointers (`*T` and `*mut T`) in Chapter 7.

</div>
</aside>

## Methods and Associated Procedures

Even though Tinoc has no classes or inheritance, you can attach procedures to a `struct` (in the same module as that struct) so calling them is easy to read:

- **Associated procedure:** `proc Counter.init(start: i32): Counter` — called on the type name (`Counter.init(5)`).
- **Receiver method:** `proc (self: &Counter) current(): i32` — called on a value (`c.current()`).

Tinoc supports five receiver forms: `(self: T)`, `(self: &T)`, `(self: &mut T)`, `(self: *T)`, and `(self: *mut T)`.

**Listing 4.2: Methods on a Struct (`code/ch04/02_methods.tnc`)**

```tinoc
import std.io;

struct Counter {
    value: i32;
}

proc Counter.init(start: i32): Counter {
    return Counter { .value = start };
}

proc (self: &Counter) current(): i32 {
    return self.&.value;
}

proc (self: &mut Counter) bump(step: i32): void {
    self.&.value += step;
}

proc main(): i32 {
    mut c = Counter.init(5);
    c.bump(3);
    c.bump(2);
    io.printlnf("counter = {}", c.current());
    return 0;
}
```

Expected output:

```text
counter = 10
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

Inside a reference method, Tinoc does not hide dereferencing. Because `self` has type `&Counter` or `&mut Counter`, you write `self.&.value`, not `self.value`. At the call site (`c.bump(3)`), Tinoc takes `&mut c` for you.

</div>
</aside>

## Function Pointers

Sometimes you want to pass a procedure as an argument to another procedure, like a custom comparator or callback. A function pointer type looks just like a procedure signature without a name:

```tinoc
proc(a: i32, b: i32): i32
```

**Listing 4.3: Passing Procedures as Callbacks (`code/ch04/03_fn_pointers.tnc`)**

```tinoc
import std.io;

proc add(a: i32, b: i32): i32 {
    return a + b;
}

proc mul(a: i32, b: i32): i32 {
    return a * b;
}

proc apply(op: proc(a: i32, b: i32): i32, x: i32, y: i32): i32 {
    return op(x, y);
}

proc main(): i32 {
    io.printlnf("add: {}", apply(add, 6, 7));
    io.printlnf("mul: {}", apply(mul, 6, 7));
    return 0;
}
```

Expected output:

```text
add: 13
mul: 42
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Tinoc function pointers are plain C-compatible function pointers with zero hidden heap allocation. You can pass them straight to C callbacks too.

</div>
</aside>

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

1. Write a `swap(a: &mut i32, b: &mut i32)` procedure and test it in `main`.
2. Add a `reset()` method to `Counter` in `code/ch04/02_methods.tnc` that sets `value` back to `0`.
3. Add a `sub(a: i32, b: i32): i32` procedure and pass it to `apply` in Listing 4.3.
4. Write a recursive `factorial(n: u64): u64` procedure and print `factorial(10)`.

</div>
</aside>
{% endraw %}
