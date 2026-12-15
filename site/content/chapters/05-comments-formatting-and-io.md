+++
title = "5. Comments, Formatting, and Console I/O"
description = "Write clear comments and doc comments, format code with tinoc fmt, and print or read text with std.io."
weight = 5

[extra]
part = 1
part_label = "Part I · Getting Started & First Programs"
short_label = "5. Comments, Formatting, and Console I/O"
+++
{% raw %}
# Chapter 5: Comments, Formatting, and Console I/O

Good code is written for humans first and computers second. In this final chapter of Part I, you will learn how to document your code, keep its style clean automatically, print formatted output, and read input from the keyboard.

## Comments and Doc Comments

Comments are ignored by the compiler—they exist to explain *why* your code does something. Tinoc has four comment forms:

- `// ...` — single-line comment.
- `/* ... */` — multi-line block comment (and unlike C, Tinoc block comments **nest** safely!).
- `/// ...` — **doc comment** attached to the declaration directly below it (no blank line in between). Your editor shows these on hover when `tinoc lsp` is running ([Chapter 29](/chapters/29-testing-lsp-and-build-modes/)).
- `//! ...` — **module doc comment** placed at the top of a file.

**Listing 5.1: Comments and Doc Comments (`code/ch05/01_comments_and_docs.tnc`)**

```tinoc
//! Chapter 5 demo: comments and doc comments.

import std.io;

/// Returns twice the input number.
proc twice(x: i32): i32 {
    /* Nested block comments work in Tinoc:
       /* inner comment does not break the outer one */
    */
    return x * 2;
}

proc main(): i32 {
    // Single-line comment
    let ans = twice(21);
    io.printlnf("twice(21) = {}", ans);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch05/01_comments_and_docs.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.20 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.55 ms
twice(21) = 42
```

## Automatic Code Formatting (`tinoc fmt`)

You do not need to waste time arguing about spaces or brace placement. Tinoc includes a built-in formatter:

```sh
tinoc fmt src/main.tnc              # formats file in place (modern style)
tinoc fmt --style classic src/      # Allman-style braces on new lines
tinoc fmt --check src/              # exits non-zero if any file needs formatting
```

You can also save your preferred style (`"modern"` or `"classic"`) inside `tinoc.tncc` ([Chapter 27](/chapters/27-packages-tncc-and-workspaces/)).

## Printing to the Console (`std.io`)

Every command-line program has two standard output channels:

- **`stdout`** (standard output) — normal program results (`io.print`, `io.println`, `io.printf`, `io.printlnf`).
- **`stderr`** (standard error) — warnings and error messages (`io.eprint`, `io.eprintln`, `io.eprintf`, `io.eprintlnf`).

Keeping errors on `stderr` means someone can redirect your normal output to a file (`./app > out.txt`) without mixing error messages into the data.

**Listing 5.2: Console Output (`code/ch05/02_console_output.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    io.print("Loading");
    io.print("... ");
    io.println("done!");

    io.printlnf("User: {}, Level: {}", "Nia", 7);
    io.printlnf("Literal braces look like {{this}} and value = {}", 99);

    io.eprintln("Note: this line goes to stderr.");
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch05/02_console_output.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.35 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.55 ms
Loading... done!
User: Nia, Level: 7
Literal braces look like {this} and value = 99
Note: this line goes to stderr.
```

Notice `{{` and `}}` inside `io.printlnf`: double braces print a literal `{` or `}` instead of acting as a placeholder.

## Reading Input from the Keyboard (`io.read_line`)

To read a line typed by the user, call `io.read_line()`. Because reading from a terminal can fail or reach end-of-input (EOF), `io.read_line()` returns `IoErr!Option(String)`.

Do not worry if `catch`, `if`, `Option`, and `defer` look new right now—we will cover every one of them step by step in [Chapter 6](/chapters/06-decisions-if-and-switch/), [Chapter 18](/chapters/18-option-missing-values/), [Chapter 19](/chapters/19-error-unions-try-and-catch/), and [Chapter 20](/chapters/20-cleanup-defer-and-errdefer/). For now, treat this short pattern as your starter recipe for reading a line safely.

**Listing 5.3: Reading a Line from `stdin` (`code/ch05/03_read_line.tnc`)**

```tinoc
import std.io;
import std.string;

proc main(): i32 {
    io.print("Enter your name: ");
    io.flush();

    let maybe_line = io.read_line() catch {
        io.eprintln("Could not read input.");
        return 1;
    };

    if maybe_line.is_some() {
        mut line = maybe_line.unwrap();
        defer line.deinit();
        let name = string.trim(line.as_str());
        io.printlnf("Hello, {}!", name);
    } else {
        io.println("(no input)");
    }
    return 0;
}
```

Exact terminal output (when you type `Ari` and press Enter):

```text
tinoc[RUN]: code/ch05/03_read_line.tnc
  ╭─[ debug · builtin ]
  ├─ front    10.12 ms  lex · parse · sema · codegen
  ├─ cc       2.10 ms  <jit>
  ╰─ ok      11.55 ms
Enter your name: Ari
Hello, Ari!
```

Two small habits in Listing 5.3 are worth remembering:

- Call `io.flush()` after `io.print("Enter your name: ")` so the prompt appears immediately before the program waits for input.
- `defer line.deinit();` frees the `String` buffer when the block ends ([Chapter 20](/chapters/20-cleanup-defer-and-errdefer/) and [Chapter 25](/chapters/25-standard-collections/)).

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

You have finished **Part I**! You now know how Tinoc compiles with `libtcc` and `clang`/`gcc`, how bytes and primitive types work, how to declare `let`/`mut`/`const`, how operators work, and how to read and print text. Next up is **Part II**, starting with `if` and `switch` in [Chapter 6](/chapters/06-decisions-if-and-switch/).

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `code/ch05/01_comments_and_docs.tnc`, `code/ch05/02_console_output.tnc`, and `code/ch05/03_read_line.tnc`.
2. Add a blank line between `/// Returns twice...` and `proc twice` in a copy of Listing 5.1 and run `tinoc check` to see Tinoc's doc-comment rule.
3. Run `tinoc fmt --check code/ch05/01_comments_and_docs.tnc`.

**Practice**

4. Write a program that prints a small receipt (item, qty, price, total) using `io.printlnf`.
5. Print a JSON-like line `{"ok": true, "code": 200}` using `io.printlnf` with `{{` and `}}`.
6. Run `code/ch05/02_console_output.tnc` and redirect `stdout` to `/dev/null` (`tinoc run code/ch05/02_console_output.tnc >/dev/null`). Notice that the `stderr` line still shows up!

**Build It**

7. Mess up the spacing in a copy of `01_comments_and_docs.tnc`, then fix it automatically with `tinoc fmt`.
8. Format the same file with `tinoc fmt --style classic` and compare it to `--style modern`.
9. Modify Listing 5.3 to ask for both a name and a favorite programming language, then print a two-line summary.

**Challenge**

10. Pipe text into Listing 5.3 from your shell (`echo "Tinoc Dev" | tinoc run code/ch05/03_read_line.tnc`) and check the output.
11. Pipe empty input into Listing 5.3 (`tinoc run code/ch05/03_read_line.tnc </dev/null`) and watch the `else` branch print `(no input)`.
12. Add a `//!` file doc comment and `///` procedure doc comments to a small helper file, then run `tinoc fmt` to confirm your doc comments stay cleanly aligned.

</div>
</aside>
{% endraw %}
