+++
title = "16. References and Raw Pointers"
description = "Understand the difference between non-null references (&T, &mut T) and nullable raw pointers (*T, *mut T), and dereference both safely."
weight = 16

[extra]
part = 4
part_label = "Part IV · Pointers, Safety & Error Handling"
short_label = "16. References and Raw Pointers"
+++
{% raw %}
# Chapter 16: References and Raw Pointers

Every variable in your program sits at a numbered address in RAM—like a house on a street. Sometimes you want to hand someone the **address** of a value instead of copying the whole value.

Tinoc splits single-item addresses into two distinct families so you always know whether an address is guaranteed to be valid or might be empty (`nullptr`):

| Type | Nullable? | Mutable? | Dereference syntax | Typical use |
| :--- | :--- | :--- | :--- | :--- |
| `&T` | Never (`nullptr` forbidden) | Read-only | `r.&` | Borrowing a value to read it |
| `&mut T` | Never (`nullptr` forbidden) | Read/Write | `r.&` | Editing a caller's variable ([Chapter 9](/chapters/09-value-vs-reference/)) |
| `*T` | Yes (`nullptr` allowed) | Read-only | `p.*` | Optional links, C interop ([Chapter 30](/chapters/30-c-interop-and-native-libs/)) |
| `*mut T` | Yes (`nullptr` allowed) | Read/Write | `p.*` | Heap blocks, mutable C buffers |

Notice the two different postfix dereference operators: **`.&`** for references and **`.*`** for raw pointers. Just by glancing at a line of code, you immediately know if you are touching a guaranteed non-null reference or a nullable raw pointer!

## Converting Between References and Raw Pointers

Taking the address of a variable with `&x` or `&mut x` always creates a **reference** (`&T` or `&mut T`). To get a raw pointer directly from a variable, Tinoc also gives you **`&raw x`** (produces `*T`) and **`&raw mut x`** (produces `*mut T`). If you already hold a reference, turning it into a raw pointer requires an explicit `@cast`:

```tinoc
let p: *i32 = &raw score;            // or @cast(*i32, &score)
let pm: *mut i32 = &raw mut score;   // or @cast(*mut i32, &mut score)
```

And whenever you have a raw pointer, always check `if p != nullptr` before writing `p.*`.

**Listing 16.1: References vs. Raw Pointers (`code/ch16/01_refs_vs_raw_ptrs.tnc`)**

```tinoc
import std.io;

proc bump_ref(r: &mut i32): void {
    r.& += 10;
}

proc read_ptr(p: *i32): i32 {
    if p == nullptr {
        return -1;
    }
    return p.*;
}

proc main(): i32 {
    mut score: i32 = 50;

    // Non-null mutable reference (&mut i32): dereference with .&
    let r: &mut i32 = &mut score;
    bump_ref(r);
    io.println("after bump_ref: ", score);

    // Nullable raw pointer (*i32): explicit cast from &i32, dereference with .*
    let p_valid: *i32 = @cast(*i32, &score);
    let p_empty: *i32 = nullptr;

    io.println("sizeof(&i32) = ", @size_of(&i32), " bytes");
    io.println("sizeof(*i32) = ", @size_of(*i32), " bytes");
    io.println("read valid ptr: ", read_ptr(p_valid));
    io.println("read null ptr:  ", read_ptr(p_empty));

    // Mutable raw pointer (*mut i32)
    let pm: *mut i32 = @cast(*mut i32, &mut score);
    if pm != nullptr {
        pm.* = 99;
    }
    io.println("after *mut write: ", score);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch16/01_refs_vs_raw_ptrs.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.20 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.30 ms
after bump_ref: 60
sizeof(&i32) = 8 bytes
sizeof(*i32) = 8 bytes
read valid ptr: 60
read null ptr:  -1
after *mut write: 99
```

Both `&i32` and `*i32` are **8 bytes** on a 64-bit CPU—zero runtime overhead for the extra compile-time safety!

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

**Already know C or C++?** Tinoc uses C23's `nullptr` keyword instead of `NULL`, and puts dereferencing at the **end** (`p.*` and `p.*.value` instead of `*p` and `p->value`). Postfix dereferencing chains cleanly from left to right without needing parentheses like `(*p).value`.

</div>
</aside>

## Linked Structures with Nullable Pointers

A classic use for `*T` is a linked list or tree node, where the last node's `next` link is `nullptr`.

**Listing 16.2: Stack-Allocated Linked Nodes (`code/ch16/02_linked_nodes.tnc`)**

```tinoc
import std.io;

struct Node {
    value: i32;
    next: *Node;
}

proc sum_list(head: *Node): i32 {
    mut total: i32 = 0;
    mut cur: *Node = head;
    while cur != nullptr {
        total += cur.*.value;
        cur = cur.*.next;
    }
    return total;
}

proc main(): i32 {
    // A small 3-node linked list on the stack using nullable *Node pointers
    let n3 = Node { .value = 30, .next = nullptr };
    let n2 = Node { .value = 20, .next = @cast(*Node, &n3) };
    let n1 = Node { .value = 10, .next = @cast(*Node, &n2) };

    io.println("list sum = ", sum_list(@cast(*Node, &n1)));
    io.println("empty sum = ", sum_list(nullptr));
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch16/02_linked_nodes.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.10 ms  lex · parse · sema · codegen
  ├─ cc       2.15 ms  <jit>
  ╰─ ok      11.25 ms
list sum = 60
empty sum = 0
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

For everyday "this value might be missing" return types, prefer **`Option($T)`** ([Chapter 18](/chapters/18-option-missing-values/)) over returning a nullable raw pointer. `Option(T).from_ptr(p)` even converts a `*T` safely into an `Option(T)` in one line!

</div>
</aside>

## Common Compile-Time Mistakes

### Mistake 1: Assigning `nullptr` to a Reference

References are guaranteed non-null. Trying to put `nullptr` in `&i32` is rejected immediately.

**Listing 16.3: Intentionally Failing — `nullptr` in a Reference (`code/ch16/fail_01_ref_cannot_be_null.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    // Compile error: references (&T) can never be nullptr
    let bad: &i32 = nullptr;
    io.println(bad.&);
    return 0;
}
```

Compiler error:

```text
error[TYPE]: type mismatch in initializer
  ╭─[ code/ch16/fail_01_ref_cannot_be_null.tnc:5:21 ]
  │
5 │     let bad: &i32 = nullptr;
  │     ──────┬──────   ^^^^^^^ cannot assign 'nullptr' to a reference
  │           ╰── variable declared here
  │
  ├─ found:    nullptr
  ├─ expected: &i32
  ├─ note:     references are always non-null in Tinoc
  ╰─ help:     use a raw pointer ('*T' or '*mut T') for nullable values
```

### Mistake 2: Writing Through a Read-Only Raw Pointer

Just like references, `*T` is read-only. You must use `*mut T` to modify the target.

**Listing 16.4: Intentionally Failing — Mutating Through `*i32` (`code/ch16/fail_02_mutate_const_ptr.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    mut x: i32 = 10;
    let p: *i32 = @cast(*i32, &x);
    p.* = 20; // Compile error: p is a read-only raw pointer (*i32)
    io.println(x);
    return 0;
}
```

Compiler error:

```text
error[SEMA]: cannot assign to immutable value
  ╭─[ code/ch16/fail_02_mutate_const_ptr.tnc:6:5 ]
  │
5 │     let p: *i32 = @cast(*i32, &x);
6 │     p.* = 20; // Compile error: p is a read-only raw pointer (*i32)
  │     ^^^ cannot assign to immutable value
  │     ╰── target here
  ╰─
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

**Never return a pointer or reference to a local variable!** Once a procedure finishes, its local stack variables are gone. Dereferencing a dangling pointer causes undefined behavior. For data that must outlive a procedure, use heap allocators in [Chapter 23](/chapters/23-stack-heap-and-allocators/).

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Declare `mut n: i32 = 12;`, create a `&mut i32` reference to it, triple `n` through the reference, and print `n`.
2. Create a `*f64` pointer set to `nullptr`, check if it is `nullptr`, and print `"empty"` when it is.
3. Print `@size_of(&u8)`, `@size_of(*u8)`, `@size_of(&f64)`, and `@size_of(*f64)`—confirm all four are identical.
4. Write `safe_read_or(p: *i32, fallback: i32): i32` that returns `p.*` when `p != nullptr`, or `fallback` otherwise.

**Practice**

5. Write `try_write(p: *mut i32, val: i32): bool` that writes `val` if `p != nullptr` and returns `true`, or returns `false` if `p == nullptr`.
6. Extend Listing 16.2 with a procedure `count_nodes(head: *Node): usize` that counts how many nodes are in the list.
7. Extend Listing 16.2 with `contains_val(head: *Node, target: i32): bool` that returns `true` if any node holds `target`.
8. Write a procedure `max_ref(a: &i32, b: &i32): &i32` that returns a reference to whichever of `a` or `b` holds the larger value.

**Build It**

9. **Mutable Linked List Updater:** Create a `MutNode { value: i32; next: *mut MutNode; }` struct and write `add_to_all(head: *mut MutNode, delta: i32): void` to add `delta` to every node in place.
10. **Binary Tree Sum:** Define `struct TreeNode { val: i32; left: *TreeNode; right: *TreeNode; }`, wire up a 5-node tree on the stack, and write a recursive `tree_sum(root: *TreeNode): i32`.
11. **Optional Target Output:** Write `divmod(a: i32, b: i32, out_rem: *mut i32): i32` that returns `a / b` and only writes the remainder `a % b` into `out_rem.*` when `out_rem != nullptr`.

**Challenge**

12. **Find Last Node:** Write `tail_node(head: *Node): *Node` that returns a pointer to the last node in a linked list (or `nullptr` if empty).
13. **Pointer Address Inspection:** Cast `&x` and `&y` (two local `i32` variables) to `usize` via `@cast(usize, @cast(*i32, &x))` and print their addresses and byte distance in stack memory.

</div>
</aside>
{% endraw %}
