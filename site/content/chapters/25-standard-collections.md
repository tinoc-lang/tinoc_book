+++
title = "25. Standard Collections"
description = "Store and manipulate dynamic data with std.collections: Vec($T), String, HashMap($K, $V), HashSet($T), Deque($T), BitSet, and StrPool."
weight = 25

[extra]
part = 5
part_label = "Part V · Generics, Comptime & Allocators"
short_label = "25. Standard Collections"
+++
{% raw %}
# Chapter 25: Standard Collections

Fixed arrays ([Chapter 11](/chapters/11-fixed-arrays/)) cannot grow, and manual `alloc_slice` calls ([Chapter 23](/chapters/23-stack-heap-and-allocators/)) make you track capacity yourself.

Tinoc's **`std.collections`** module re-exports seven ready-to-use, heap-backed data structures so you can import exactly what you need in one line:

```tinoc
import std.collections : Vec, String, HashMap, HashSet, Deque;
```

| Collection | What it is | Best for |
| :--- | :--- | :--- |
| `Vec($T)` | Dynamic growable array | General-purpose lists of any type |
| `String` | Owned, growable, NUL-terminated UTF-8 text | Building and editing strings at runtime |
| `HashMap($K, $V)` | Open-addressing hash map | Fast O(1) key-to-value lookup |
| `HashSet($T)` | Hash-based set of unique values | Membership checks, deduplication, set math |
| `Deque($T)` | Ring-buffer double-ended queue | Fast O(1) push/pop at both front and back |
| `BitSet` | Compact bit array (64-bit words) | Dense boolean flags and integer sets |
| `StrPool` | Arena-backed string interner (`u32` IDs) | Deduplicating repeated strings in compilers/parsers |

Every collection follows the same simple lifecycle: **`.init()`** (or `.with_capacity(n)`, plus **`.init_in(alloc)`** on `Vec` and `String` when you want a custom allocator like `TrackingAllocator` or `Arena`) paired immediately with **`defer x.deinit();`**.

## `Vec($T)` and `String`

- **`Vec($T)`** grows automatically when you `.push(val)` or `.append_slice(slice)`. You can read safely with `.get(i)` / `.first()` / `.last()` / `.pop()` (all returning `Option($T)`), or pass its contents to any slice procedure using `.as_slice()` / `.as_mut_slice()`!
- **`String`** is the owned, mutable cousin of `str` ([Chapter 13](/chapters/13-strings-bytes-and-utf8/)). Append text with `.push_str(...)`, `.push_byte(...)`, `.push_char(...)`, or `.push_u64(...)`, and borrow a read-only `str` view anytime with `.as_str()`.

**Listing 25.1: Dynamic Lists with `Vec` and Text Building with `String` (`code/ch25/01_vec_and_string.tnc`)**

```tinoc
import std.io;
import std.collections : Vec, String;

proc main(): i32 {
    // Dynamic growable array Vec(i32)
    mut nums = Vec(i32).init();
    defer nums.deinit();

    nums.push(10);
    nums.push(20);
    nums.push(30);

    let extra: [2]i32 = [40, 50];
    nums.append_slice(extra[..]);

    io.println("vec len=", nums.len(), ", first=", nums.first().unwrap(), ", last=", nums.last().unwrap());
    let popped = nums.pop();
    io.println("popped=", popped.unwrap(), ", new len=", nums.len());

    // Owned, growable UTF-8 String
    mut greeting = String.from_str("Hello, ");
    defer greeting.deinit();

    greeting.push_str("Tinoc v");
    greeting.push_u64(1);
    greeting.push_byte('!');
    io.println("String: \"", greeting.as_str(), "\" (len=", greeting.len(), ")");
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch25/01_vec_and_string.tnc
  ╭─[ debug · builtin ]
  ├─ front   19.40 ms  lex · parse · sema · codegen
  ├─ cc       3.80 ms  <jit>
  ╰─ ok      23.20 ms
vec len=5, first=10, last=50
popped=50, new len=4
String: "Hello, Tinoc v1!" (len=16)
```

## `HashMap($K, $V)`, `HashSet($T)`, and `Deque($T)`

- **`HashMap($K, $V)`:** Insert with `.put(k, v)` (or `.put_if_absent(k, v)`), look up with `.get(k)` (`Option($V)`) or `.get_or(k, fallback)`, mutate in place via `.get_ptr(k)`, remove with `.remove(k)`, and iterate entries with `.iter()`.
- **`HashSet($T)`:** Insert unique values with `.insert(v)` (returns `false` if already present), check `.contains(v)`, and compute `.union_with(&other)`, `.intersect(&other)`, or `.difference(&other)`.
- **`Deque($T)`:** Push and pop from either end in O(1) with `.push_front`, `.push_back`, `.pop_front`, and `.pop_back`.

**Listing 25.2: `HashMap`, `HashSet`, and `Deque` (`code/ch25/02_hashmap_set_deque.tnc`)**

```tinoc
import std.io;
import std.collections : HashMap, HashSet, Deque;

proc main(): i32 {
    // 1. HashMap(str, i32): fast key-value lookup
    mut scores = HashMap(str, i32).init();
    defer scores.deinit();

    scores.put("asha", 95);
    scores.put("kiran", 88);
    scores.put("dev", 91);

    io.println("asha score:  ", scores.get_or("asha", 0));
    io.println("guest score: ", scores.get_or("guest", -1));
    io.println("has kiran:   ", scores.contains("kiran"));

    // 2. HashSet(i32): unique values and set operations
    mut a = HashSet(i32).init();
    defer a.deinit();
    a.insert(1);
    a.insert(2);
    a.insert(3);
    a.insert(2); // duplicate ignored

    mut b = HashSet(i32).init();
    defer b.deinit();
    b.insert(2);
    b.insert(3);
    b.insert(4);

    mut common = a.intersect(&b);
    defer common.deinit();
    io.println("set a len=", a.len(), ", intersect len=", common.len(), ", has 3=", common.contains(3));

    // 3. Deque(i32): O(1) push/pop at both ends
    mut q = Deque(i32).init();
    defer q.deinit();
    q.push_back(20);
    q.push_front(10);
    q.push_back(30);
    let front = q.pop_front().unwrap();
    let back = q.pop_back().unwrap();
    io.println("deque front=", front, ", back=", back, ", left=", q.len());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch25/02_hashmap_set_deque.tnc
  ╭─[ debug · builtin ]
  ├─ front   22.10 ms  lex · parse · sema · codegen
  ├─ cc       4.25 ms  <jit>
  ╰─ ok      26.35 ms
asha score:  95
guest score: -1
has kiran:   true
set a len=3, intersect len=2, has 3=true
deque front=10, back=30, left=1
```

## `BitSet` and `StrPool`

When you need compact bit flags or fast string deduplication, `std.collections` includes two more focused tools:

- **`BitSet`:** Store thousands of boolean flags in packed 64-bit words. Create with `BitSet.init()` (empty) or `BitSet.with_bits(num_bits)` + `defer bs.deinit();`, then use `.set(i)`, `.clear(i)`, `.toggle(i)`, `.test(i)`, `.count_ones()`, and bitwise `.union_in_place(&other)`, `.intersect_in_place(&other)`, and `.diff_in_place(&other)`.
- **`StrPool`:** Intern repeated strings into an internal arena so each unique string gets a compact `u32` ID (`StrId`). Create with `StrPool.init()` + `defer pool.deinit();`, intern with `let id = pool.intern("tinoc");`, and look up the stored `str` anytime with `pool.get(id)`. Comparing two interned strings becomes a single integer comparison!

## Common Compile-Time Mistake: Wrong Element Type in a Collection

Because collections are generic types (`Vec(i32)`), pushing the wrong type is caught immediately at compile time.

**Listing 25.3: Intentionally Failing — Pushing `str` into `Vec(i32)` (`code/ch25/fail_01_vec_wrong_type.tnc`)**

```tinoc
import std.io;
import std.collections : Vec;

proc main(): i32 {
    mut nums = Vec(i32).init();
    defer nums.deinit();
    // Compile error: cannot push a str into Vec(i32)
    nums.push("not a number");
    io.println(nums.len());
    return 0;
}
```

Compiler error:

```text
error[TYPE]: argument type mismatch
  ╭─[ code/ch25/fail_01_vec_wrong_type.tnc:8:15 ]
  │
7 │     // Compile error: cannot push a str into Vec(i32)
8 │     nums.push("not a number");
  │               ^^^^^^^^^^^^^^ has type 'str', expected 'i32'
  │
  ├─ found:    str
  ╰─ expected: i32
```

You have now completed **Part V**! You can write zero-cost generic libraries, compile-time reflection, custom allocator strategies, and real data structures. In **Part VI** ([Chapter 26](/chapters/26-modules-and-imports/)), we move to **Projects, Standard Library, Tooling, and C Interop**!

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Create a `Vec(i32)`, push the numbers `1` through `10`, call `nums.reverse()`, and print `nums.first()` and `nums.last()`.
2. Use `slice.sort(nums.as_mut_slice())` to sort a `Vec(i32)` in place!
3. Build a `String` starting from `"Tinoc"`, append `" is fast"` with `push_str`, and check `s.starts_with("Tinoc")` and `s.contains("fast")`.
4. Create a `HashMap(str, u16)` of 3 service ports (`"http" -> 80`, `"https" -> 443`, `"ssh" -> 22`), remove `"ssh"`, and print the remaining `.len()`.

**Practice**

5. Iterate over every entry in a `HashMap(str, i32)` using `mut it = m.iter();` and `it.next()` (`MapEntry` has `.key` and `.val`), printing each pair.
6. Use `HashSet(str)` to count how many **unique** words appear in `"go rust tinoc zig tinoc rust"` (split with `string.split`).
7. Use a `Deque(str)` as a FIFO queue: push 4 tasks with `push_back`, then process and print them in order with `pop_front`.
8. Test `Vec.swap_remove(1)` vs `Vec.remove(1)` on `[10, 20, 30, 40]` and print how the remaining order differs!

**Build It**

9. **Word Frequency Counter:** Given `"red blue red green blue red"`, split words and count each word's frequency inside a `HashMap(str, i32)` using `get_ptr` (or `get_or` + `put`).
10. **Set Algebra Demo:** Create two `HashSet(i32)` sets and print the lengths of their `union_with`, `intersect`, and `difference` (remember `defer .deinit()` on each!).
11. **Comma-Separated Builder:** Write `join_ints(xs: []i32): String` that formats a slice of integers into `"1, 2, 3"` inside a `String` (using `String.with_capacity`).

**Challenge**

12. **Custom-Allocator `Vec`:** Create a `Vec(i32).init_in(tracker.allocator())` backed by a `TrackingAllocator` ([Chapter 24](/chapters/24-arenas-buffers-pools-tracking/)), push 100 items, call `shrink_to_fit()`, `deinit()`, and assert `!tracker.has_leaks()`.
13. **Undo/Redo Stack Pair:** Build a tiny text editor history using two `Vec(str)` stacks (`undo` and `redo`) with `do_action`, `undo`, and `redo` procedures.

</div>
</aside>
{% endraw %}
