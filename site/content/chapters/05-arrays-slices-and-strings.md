+++
title = "5. Arrays, Slices, and Strings"
description = "Work with fixed arrays, safe fat-pointer slices, std.slice helpers, and UTF-8 strings."
weight = 5

[extra]
part = 1
part_label = "Part I · Getting Started & First Programs"
short_label = "5. Arrays, Slices, and Strings"
+++
{% raw %}
# Chapter 5: Arrays, Slices, and Strings

In C, passing an array to a function silently drops its length, so you always pass `(ptr, len)` by hand. Tinoc fixes this with **slices**: a tiny `{ ptr, len }` view that travels together as one value.

## Fixed Arrays and Slices

- **`[N]T`** is a fixed-size array stored directly by value. Its length `N` is known at compile time.
- **`[]T`** is a read-only slice viewing a contiguous sequence of `T`.
- **`[]mut T`** is a mutable slice that lets you change elements in place.

You create a slice from an array with `[lo..hi]`, `[..hi]`, `[lo..]`, or `[..]` (the whole array).

**Listing 5.1: Arrays and Slices (`code/ch05/01_arrays_and_slices.tnc`)**

```tinoc
import std.io;

proc sum_slice(nums: []i32): i32 {
    mut total: i32 = 0;
    for nums -> n {
        total += n;
    }
    return total;
}

proc double_all(nums: []mut i32): void {
    for 0..nums.len -> i {
        nums[i] *= 2;
    }
}

proc main(): i32 {
    mut arr: [5]i32 = [1, 2, 3, 4, 5];
    io.printlnf("arr.len = {}", arr.len);

    let mid: []i32 = arr[1..4];
    io.printlnf("sum(arr[1..4]) = {}", sum_slice(mid));

    double_all(arr[..]);
    io.printlnf("after double_all, sum = {}", sum_slice(arr[..]));
    return 0;
}
```

Expected output:

```text
arr.len = 5
sum(arr[1..4]) = 9
after double_all, sum = 30
```

Notice that `arr[1..4]` includes indexes `1`, `2`, and `3` (`2 + 3 + 4 = 9`), and stops right before `4`. Also notice that a `[]mut T` automatically works wherever a read-only `[]T` is expected.

## Useful Helpers in `std.slice`

`std.slice` gives you sorting, searching, reversing, summing, and deduplication without writing loops by hand.

**Listing 5.2: Working with `std.slice` (`code/ch05/02_std_slice.tnc`)**

```tinoc
import std.io;
import std.slice;

proc main(): i32 {
    mut data: [5]i32 = [40, 10, 50, 20, 30];
    let view: []mut i32 = data[..];

    slice.sort(view);
    io.printlnf("sorted: {}, {}, {}, {}, {}", data[0], data[1], data[2], data[3], data[4]);
    io.printlnf("sum={}, has 30={}", slice.sum(data[..]), slice.contains(data[..], 30));

    let found = slice.binary_search(data[..], 30);
    if found.is_some() {
        io.printlnf("30 is at index {}", found.unwrap());
    }

    slice.reverse(view);
    io.printlnf("reversed first={}", data[0]);
    return 0;
}
```

Expected output:

```text
sorted: 10, 20, 30, 40, 50
sum=150, has 30=true
30 is at index 2
reversed first=50
```

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

When calling a generic procedure like `slice.sort(s: []mut $T)`, bind `let view: []mut i32 = data[..];` first so the compiler knows you want a mutable slice rather than an immutable `[]i32`.

</div>
</aside>

## Strings (`str`) and UTF-8

A `str` in Tinoc is an immutable UTF-8 fat view (`{ ptr: [*]u8, len: usize }`). Because it stores its length, `str` does **not** rely on a `\0` byte at the end (when you talk to C libraries, you use `c_str` instead).

Two standard modules handle almost all text work without allocating heap memory:

- **`std.string`** — `trim`, `starts_with`, `ends_with`, `contains`, `split`, `lines`, `parse_i64`, `parse_u64`, `parse_f64`, `parse_bool`.
- **`std.utf8`** — `is_valid`, `codepoint_count`, `decode_first`, `encode`, and ASCII helpers.

**Listing 5.3: Strings, Splitting, Parsing, and UTF-8 (`code/ch05/03_strings_and_utf8.tnc`)**

```tinoc
import std.io;
import std.string;
import std.utf8;

proc main(): i32 {
    let raw: str = "  hello, tinoc!  ";
    let clean = string.trim(raw);
    io.printlnf("trimmed: '{}'", clean);
    io.printlnf("starts_with('hello'): {}", string.starts_with(clean, "hello"));

    // Split by comma
    mut parts = string.split("red,green,blue", ",");
    loop {
        let next = parts.next();
        if next.is_none() {
            break;
        }
        io.printlnf("- {}", next.unwrap());
    }

    // Parse an integer from text
    let port = string.parse_i64("8080") catch 0;
    io.printlnf("port = {}", port);

    // Bytes vs UTF-8 code points
    let word: str = "café";
    let chars = utf8.codepoint_count(word) catch 0;
    io.printlnf("'{}': bytes={}, codepoints={}, valid={}",
        word, word.len, chars, utf8.is_valid(word));
    return 0;
}
```

Expected output:

```text
trimmed: 'hello, tinoc!'
starts_with('hello'): true
- red
- green
- blue
port = 8080
'café': bytes=5, codepoints=4, valid=true
```

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

`word.len` counts **bytes**, not characters. In `"café"`, `é` takes 2 bytes in UTF-8, so `word.len` is `5` while `utf8.codepoint_count(word)` is `4`.

</div>
</aside>

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

`string.trim` and `string.split` return slices pointing into the original `str`. They do zero heap allocation, so they are very fast.

</div>
</aside>

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

1. Write a `max_in_slice(nums: []i32): i32` procedure and test it on `[7, 2, 19, 4, 11]`.
2. Use `slice.sort` and `slice.dedup` on `[3, 1, 2, 3, 2, 1]` and print the unique count.
3. Split `"10,20,30,40"` with `string.split`, parse each piece with `string.parse_i64`, and print the sum.
4. Check `word.len` vs. `utf8.codepoint_count(word)` on a word with emoji or non-ASCII letters.

</div>
</aside>
{% endraw %}
