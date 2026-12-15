+++
title = "10. Associated Procedures, Receiver Procedures, and Function Pointers"
description = "Attach associated and receiver procedures to structs, and pass procedures around as function pointers."
weight = 10

[extra]
part = 2
part_label = "Part II · Control Flow & Procedures"
short_label = "10. Associated Procedures, Receiver Procedures, and Function Pointers"
+++
{% raw %}
# Chapter 10: Associated Procedures, Receiver Procedures, and Function Pointers

Tinoc is a procedural language—it has no classes or inheritance. Still, grouping procedures with the data they work on makes code much easier to read. Tinoc gives you **Associated Procedures**, **Receiver Procedures** (often called methods in other languages), and **Function Pointers**.

## Associated Procedures and Receiver Procedures

We will study `struct` in full detail in [Chapter 14](/chapters/14-structs-and-data-layout/). For now, think of a `struct` as a small bundle of named fields (like `BankAccount` holding `owner` and `balance`).

In the **same module** where a type is defined, you can attach two kinds of procedures to it:

- **Associated Procedure:** `proc TypeName.name(args...): Ret` — called on the type name (for example `BankAccount.open(...)`).
- **Receiver Procedure (method):** `proc (self: ReceiverType) name(args...): Ret` — called on a value using dot syntax (`acct.deposit(250)`).

Tinoc supports **five receiver forms**:

| Receiver | What it receives | How you read a field inside |
| :--- | :--- | :--- |
| `(self: T)` | A copy of the value | `self.field` |
| `(self: &T)` | Read-only non-null reference | `self.&.field` |
| `(self: &mut T)` | Mutable non-null reference | `self.&.field` |
| `(self: *T)` | Read-only raw pointer ([Chapter 16](/chapters/16-references-and-raw-pointers/)) | `self.*.field` |
| `(self: *mut T)` | Mutable raw pointer ([Chapter 16](/chapters/16-references-and-raw-pointers/)) | `self.*.field` |

**Listing 10.1: Associated and Receiver Procedures (`code/ch10/01_methods.tnc`)**

```tinoc
import std.io;

struct BankAccount {
    owner: str;
    balance: i64;
}

// Associated procedure (called on the type name)
proc BankAccount.open(owner: str, initial: i64): BankAccount {
    return BankAccount { .owner = owner, .balance = initial };
}

// Read-only reference receiver procedure
proc (self: &BankAccount) print_summary(): void {
    io.printlnf("{}: {} cents", self.&.owner, self.&.balance);
}

// Mutable reference receiver procedure
proc (self: &mut BankAccount) deposit(amount: i64): void {
    if amount > 0 {
        self.&.balance += amount;
    }
}

// By-value receiver procedure (works on a copy)
proc (self: BankAccount) is_empty(): bool {
    return self.balance == 0;
}

proc main(): i32 {
    mut acct = BankAccount.open("Kiran", 500);
    acct.deposit(250);
    acct.print_summary();
    io.printlnf("empty? {}", acct.is_empty());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch10/01_methods.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.45 ms  lex · parse · sema · codegen
  ├─ cc       2.15 ms  <jit>
  ╰─ ok      11.60 ms
Kiran: 750 cents
empty? false
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

Inside a `&T` or `&mut T` receiver procedure, Tinoc keeps dereferencing explicit: write **`self.&.balance`**, not `self.balance`. At the call site (`acct.deposit(250)`), Tinoc passes `&mut acct` automatically (and refuses if `acct` was declared with `let` instead of `mut`).

</div>
</aside>

## Function Pointers

Sometimes you want to pass *behavior* into a procedure—for example, telling a sorting procedure ([Chapter 12](/chapters/12-slices-and-std-slice/)) how to compare two items, or choosing an operation at runtime.

A **function pointer type** looks just like a `proc` signature without a name:

```tinoc
proc(a: i32, b: i32): i32
```

(Parameter names in the type are optional, so `proc(i32, i32): i32` also works.)

**Listing 10.2: Function Pointers (`code/ch10/02_fn_pointers.tnc`)**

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
    // Store a procedure in a variable
    let chosen: proc(a: i32, b: i32): i32 = add;
    io.printlnf("chosen(4, 5) = {}", chosen(4, 5));

    // Pass procedures as arguments
    io.printlnf("apply(add, 6, 7) = {}", apply(add, 6, 7));
    io.printlnf("apply(mul, 6, 7) = {}", apply(mul, 6, 7));
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch10/02_fn_pointers.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.40 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.50 ms
chosen(4, 5) = 9
apply(add, 6, 7) = 13
apply(mul, 6, 7) = 42
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Tinoc function pointers are plain non-capturing C function pointers with zero heap allocation. You can store them in structs (this is how `std.mem.Allocator` works in [Chapter 23](/chapters/23-stack-heap-and-allocators/)) or pass them straight to C libraries ([Chapter 30](/chapters/30-c-interop-and-native-libs/)).

</div>
</aside>

You have now finished **Part II**! You can branch, loop, write procedures, pass references safely, attach associated and receiver procedures to structs, and pass function pointers. Next up is **Part III**, starting with fixed arrays in [Chapter 11](/chapters/11-fixed-arrays/).

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `code/ch10/01_methods.tnc` and `code/ch10/02_fn_pointers.tnc`.
2. In Listing 10.1, change `mut acct` to `let acct` and run `tinoc check` to see why `acct.deposit(250)` requires `mut`.
3. Add a `sub(a: i32, b: i32): i32` procedure to Listing 10.2 and call `apply(sub, 20, 8)`.

**Practice**

4. Add a `withdraw(amount: i64): bool` receiver procedure to `BankAccount` that subtracts `amount` and returns `true` only if `amount > 0` and `amount <= self.&.balance`.
5. Create a `Counter` struct with `Counter.init()`, `inc()`, `dec()`, and `value(): i32`.
6. Create a `Rect` struct (`w: i32`, `h: i32`) with `Rect.new(w, h)`, `area(): i32`, and `scale(factor: i32)` (`&mut Rect`).
7. Write a `run_twice(f: proc(x: i32): i32, val: i32): i32` procedure that returns `f(f(val))` and test it with `double_val`.

**Build It**

8. Write a `Timer` struct (`seconds: i32`) with `tick()` (adds 1), `add_minutes(m: i32)`, and `print_mm_ss()` (prints minutes and seconds using `/` and `%`).
9. Write a `pick_op(symbol: char): proc(a: i32, b: i32): i32` procedure using `switch` ([Chapter 6](/chapters/06-decisions-if-and-switch/)) that returns `add`, `sub`, or `mul`.
10. Add a `transfer_to(other: &mut BankAccount, amount: i64): bool` receiver procedure to `BankAccount` and test moving money between two accounts.

**Challenge**

11. Store a `proc(x: i32): i32` function pointer as a field inside a `struct Transform { step: proc(x: i32): i32; }` and call it through a receiver procedure.
12. Why does Tinoc require receiver procedures to be declared in the same module as their owner struct? Think about what happens in large projects if any file could attach random procedures to `i32` or `BankAccount`.

</div>
</aside>
{% endraw %}
