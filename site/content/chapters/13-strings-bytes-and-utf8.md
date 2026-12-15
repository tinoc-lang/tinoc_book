+++
title = "13. Strings, Bytes, and UTF-8"
description = "Understand how str stores UTF-8 bytes, search and parse text with std.string, decode codepoints with std.utf8, and format text with std.fmt."
weight = 13

[extra]
part = 3
part_label = "Part III · Compound Data & Text"
short_label = "13. Strings, Bytes, and UTF-8"
+++
{% raw %}
# Chapter 13: Strings, Bytes, and UTF-8

Text is everywhere in software—file paths, user input, error messages, and network data. In Tinoc, the built-in text type `str` is simple, fast, and honest about how computers actually store text.

## How `str` Works in Memory

A `str` in Tinoc is an **immutable UTF-8 byte slice**: a 16-byte fat pointer (`ptr` + `len`), just like `[]u8` from [Chapter 12](/chapters/12-slices-and-std-slice/).

Two key consequences follow right away:

1. **`s.len` counts bytes, not visual characters.** For plain English ASCII text like `"Tinoc"`, every letter is 1 byte, so `"Tinoc".len` is `5`. For non-ASCII UTF-8 characters like `é` (2 bytes) or emojis (4 bytes), `.len` is larger than the number of characters you see on screen.
2. **Indexing `s[i]` returns a single `u8` byte**, not a character.

String literals support standard escape sequences: `\n` (newline), `\r` (carriage return), `\t` (tab), `\0` (null byte), `\\`, `\'`, `\"`, and `\xHH` (a raw hex byte).

**Listing 13.1: `str` Layout, Bytes, and Escapes (`code/ch13/01_str_and_bytes.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    let ascii: str = "Tinoc";
    let cafe: str = "caf\xc3\xa9"; // UTF-8 for "café" (é is 2 bytes: 0xC3 0xA9)

    io.println("sizeof(str) = ", @size_of(str), " bytes");
    io.println("ascii = \"", ascii, "\", byte len = ", ascii.len);
    io.println("cafe  = \"", cafe, "\", byte len = ", cafe.len);

    // Direct byte indexing returns u8
    let first_byte: u8 = ascii[0];
    io.println("ascii[0] byte value = ", first_byte, " ('T' is 84)");

    // Common escape sequences
    io.println("Line 1\n\tTabbed line 2 with \"quotes\" and \\backslash\\");
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch13/01_str_and_bytes.tnc
  ╭─[ debug · builtin ]
  ├─ front    8.75 ms  lex · parse · sema · codegen
  ├─ cc       2.05 ms  <jit>
  ╰─ ok      10.80 ms
sizeof(str) = 16 bytes
ascii = "Tinoc", byte len = 5
cafe  = "café", byte len = 5
ascii[0] byte value = 84 ('T' is 84)
Line 1
	Tabbed line 2 with "quotes" and \backslash\
```

Notice `"café"` has **4 characters** (`c`, `a`, `f`, `é`), but `cafe.len` is **5 bytes** because `é` takes 2 bytes (`0xC3` and `0xA9`) in UTF-8.

## Zero-Allocation Text Work with `std.string`

Most everyday string tasks—trimming spaces, checking prefixes, splitting lines, and parsing numbers—do **not** need to allocate new memory. Because `str` is a view, `std.string` can return sub-views right inside the original text!

Here are the most useful zero-allocation procedures in `std.string`:

- **Inspecting:** `is_empty`, `eq`, `cmp`, `eq_ignore_ascii_case`, `starts_with`, `ends_with`, `contains`, `count`, `index_of`, `last_index_of`
- **Slicing & Trimming:** `trim`, `trim_start`, `trim_end`, `strip_prefix`, `strip_suffix`, `slice_range`
- **Iterating:** `split(s, sep)` (returns `SplitIter`), `split_byte(s, b)`, `lines(s)` (returns `LineIter`)
- **Parsing:** `parse_i64`, `parse_u64`, `parse_i64_radix`, `parse_f64`, `parse_bool`

In the listing below, we use `catch` to supply a fallback value if parsing fails (for example, `string.parse_i64("-420") catch 0`). We cover Tinoc's full error-handling system (`!` error unions and `catch`) in [Chapter 18](/chapters/18-option-missing-values/) and [Chapter 19](/chapters/19-error-unions-try-and-catch/).

**Listing 13.2: Trimming, Splitting, and Parsing with `std.string` (`code/ch13/02_std_string.tnc`)**

```tinoc
import std.io;
import std.string;

proc main(): i32 {
    let raw: str = "   prefix:tinoc-v1   ";
    let clean: str = string.trim(raw);
    io.println("trimmed: \"", clean, "\"");
    io.println("starts_with prefix: ", string.starts_with(clean, "prefix:"));
    io.println("contains tinoc:     ", string.contains(clean, "tinoc"));

    let stripped = string.strip_prefix(clean, "prefix:");
    if stripped.is_some() {
        io.println("stripped: \"", stripped.unwrap(), "\"");
    }

    // Splitting a CSV line without any heap allocation
    let csv: str = "red,green,blue";
    mut it = string.split(csv, ",");
    mut idx: usize = 0;
    while true {
        let part = it.next();
        if !part.is_some() {
            break;
        }
        io.println("part[", idx, "] = ", part.unwrap());
        idx += 1;
    }

    // Parsing numbers and booleans from text
    let n: i64 = string.parse_i64("-420") catch 0;
    let f: f64 = string.parse_f64("3.1415") catch 0.0;
    let b: bool = string.parse_bool("true") catch false;
    io.println("parsed: n=", n, ", f=", f, ", b=", b);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch13/02_std_string.tnc
  ╭─[ debug · builtin ]
  ├─ front   13.40 ms  lex · parse · sema · codegen
  ├─ cc       2.85 ms  <jit>
  ╰─ ok      16.25 ms
trimmed: "prefix:tinoc-v1"
starts_with prefix: true
contains tinoc:     true
stripped: "tinoc-v1"
part[0] = red
part[1] = green
part[2] = blue
parsed: n=-420, f=3.1415, b=true
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

`std.string` also has arena-allocating helpers like `concat`, `join`, `repeat`, `replace`, `to_upper_ascii`, and `to_lower_ascii` when you need to build brand-new strings in bulk. We cover `Arena` allocators in [Chapter 23](/chapters/23-stack-heap-and-allocators/) and [Chapter 24](/chapters/24-arenas-buffers-pools-tracking/).

</div>
</aside>

## Unicode Codepoints (`std.utf8`) and Formatting (`std.fmt`)

When you need real character counts or want to walk Unicode codepoints one by one, use **`std.utf8`**:

- `utf8.is_valid(s)` — checks whether a `str` contains valid UTF-8 byte sequences.
- `utf8.codepoint_count(s)` — counts Unicode codepoints (not bytes).
- `utf8.CodepointIter.init(s)` — creates an iterator whose `.next(&mut cp)` receiver procedure decodes each `u32` codepoint.
- `utf8.encode(cp, out)` and `utf8.decode_first(s)` — encode or decode individual codepoints.
- ASCII helpers like `utf8.is_alpha`, `utf8.is_digit`, `utf8.to_upper_ascii`, and `utf8.to_lower_ascii`.

When you need to format numbers into hex, binary, fixed-precision decimals, or `{}` templates, use **`std.fmt`** together with a heap-allocated `String` buffer (`std.collections.string`). Notice `defer buf.deinit();`—we explain `defer` in [Chapter 20](/chapters/20-cleanup-defer-and-errdefer/) and `String` in [Chapter 25](/chapters/25-standard-collections/). For now, know that `defer` guarantees `deinit()` runs automatically when `main` exits so no memory leaks.

**Listing 13.3: `std.utf8` and `std.fmt` (`code/ch13/03_utf8_and_fmt.tnc`)**

```tinoc
import std.io;
import std.utf8;
import std.fmt;
import std.collections.string as strbuf;

proc main(): i32 {
    let word: str = "caf\xc3\xa9!"; // 5 characters, 6 bytes in UTF-8
    io.println("valid UTF-8: ", utf8.is_valid(word));
    io.println("bytes:       ", word.len);

    let count: usize = utf8.codepoint_count(word) catch 0;
    io.println("codepoints:  ", count);

    // Walk every Unicode codepoint
    mut it = utf8.CodepointIter.init(word);
    mut cp: u32 = 0;
    io.print("codepoints:  ");
    mut first: bool = true;
    while it.next(&mut cp) {
        if !first { io.print(", "); }
        io.print(cp);
        first = false;
    }
    io.println("");

    // Format numbers and text with std.fmt (uses heap String; freed by defer)
    mut hex_buf = strbuf.String.init();
    defer hex_buf.deinit();
    fmt.format_hex(&mut hex_buf, 255);

    mut pi_buf = strbuf.String.init();
    defer pi_buf.deinit();
    fmt.format_f64_prec(&mut pi_buf, 3.1415926, 2);

    mut msg = fmt.format("255 in hex = {}, pi = {}", hex_buf.as_str(), pi_buf.as_str());
    defer msg.deinit();
    io.println(msg.as_str());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch13/03_utf8_and_fmt.tnc
  ╭─[ debug · builtin ]
  ├─ front   18.40 ms  lex · parse · sema · codegen
  ├─ cc       3.60 ms  <jit>
  ╰─ ok      22.00 ms
valid UTF-8: true
bytes:       6
codepoints:  5
codepoints:  99, 97, 102, 233, 33
255 in hex = 0xff, pi = 3.14
```

Look at those 5 codepoints: `99` (`'c'`), `97` (`'a'`), `102` (`'f'`), `233` (`'é'`), and `33` (`'!'`).

## Common Compile-Time Mistake: Mutating a `str`

Because `str` is always read-only, you cannot overwrite bytes inside it—even if you want to capitalize the first letter.

**Listing 13.4: Intentionally Failing — Mutating `str` (`code/ch13/fail_01_mutate_str.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    let s: str = "hello";
    s[0] = 'H'; // Compile error: str is an immutable UTF-8 view
    io.println(s);
    return 0;
}
```

Compiler error:

```text
error[SEMA]: expression is not assignable
  ╭─[ code/ch13/fail_01_mutate_str.tnc:5:5 ]
  │
4 │     let s: str = "hello";
5 │     s[0] = 'H'; // Compile error: str is an immutable UTF-8 view
  │     ^^^^ expression is not assignable
6 │     io.println(s);
  │
  ╰─ expected: a mutable variable, struct field, or dereferenced pointer/reference
```

If you need editable text, use a `[]mut u8` byte buffer or a heap-owned `String` ([Chapter 25](/chapters/25-standard-collections/)).

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Print the byte length and codepoint count of `"hello"` and `"caf\xc3\xa9"`.
2. Use `string.eq_ignore_ascii_case` to compare `"Tinoc"` and `"tInOc"`.
3. Use `string.trim` and `string.is_empty` to check whether `"   \t\n  "` is blank.
4. Parse `"1024"` with `string.parse_u64` and `"false"` with `string.parse_bool`, then print both.

**Practice**

5. Use `string.lines` to count how many lines are in `"alpha\nbeta\ngamma\ndelta"` and print each line with its 1-based line number.
6. Write a procedure `count_digits(s: str): usize` that loops through the bytes of `s` and counts how many pass `utf8.is_digit`.
7. Use `string.strip_suffix` to remove `".tnc"` from `"main.tnc"` and print `"main"`.
8. Format the integer `42` in binary (`fmt.format_bin`), octal (`fmt.format_oct`), and hex (`fmt.format_hex`) and print all three.

**Build It**

9. **Key-Value Parser:** Given `"host=localhost\nport=8080\ndebug=true"`, iterate lines with `string.lines`, split each line on `"="`, and print the key and value.
10. **CSV Sum:** Given `"12, 45, 7, 100, -4"`, split on `","`, trim each piece with `string.trim`, parse with `string.parse_i64`, and print the total sum.
11. **UTF-8 Byte-Width Report:** Walk a multi-byte UTF-8 string with `utf8.CodepointIter` and print how many 1-byte, 2-byte, 3-byte, and 4-byte codepoints it contains (using `utf8.char_len(cp)`).

**Challenge**

12. **Palindrome Checker (ASCII):** Write `is_palindrome(s: str): bool` that checks if an ASCII string reads the same forward and backward, ignoring letter case with `utf8.to_lower_ascii`.
13. **Aligned Receipt Table:** Use `fmt.format_pad_left` and `fmt.format_pad_right` with `fmt.format_f64_prec` to print a neatly aligned 3-item grocery receipt.

</div>
</aside>
{% endraw %}
