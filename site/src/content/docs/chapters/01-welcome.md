---
title: "1. Welcome to Tinoc"
description: "Set up Tinoc, run your first program, and see how the compiler works."
---

# Chapter 1: Welcome to Tinoc

Tinoc is a procedural systems language that compiles to clean C11 or C23 and then into a fast native binary. It gives you direct control over memory like C, but with slices, clear error handling, explicit allocators, and a modern toolchain out of the box.

This book targets **Tinoc `beta-v1.0-p1`** (and `v1.0-p1`). Every code listing in this book is a real `.tnc` file tested with the real compiler.

## Your First Tinoc Program

Let's jump straight into code. Save the lines below as `hello.tnc` (or open `code/ch01/01_hello.tnc`).

**Listing 1.1: Hello World (`code/ch01/01_hello.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    io.println("Hello, Tinoc!");
    io.printlnf("Tinoc {} is ready.", "beta-v1.0-p1");
    return 0;
}
```

Run it from your terminal:

```bash
tinoc run code/ch01/01_hello.tnc
```

Expected output:

```text
Hello, Tinoc!
Tinoc beta-v1.0-p1 is ready.
```

Here is what each line does:

- `import std.io;` brings in the standard I/O module under the name `io`.
- `proc main(): i32` is where every Tinoc program starts. Tinoc uses `proc` instead of `fn` or `def`, and `main` returns an `i32` exit code (`0` means success).
- `io.println(...)` prints any values and adds a newline.
- `io.printlnf("...", args...)` replaces each `{}` with the next argument.

:::note
If `tinoc` cannot find `clang` on your machine, you can pick another C compiler with `--cc gcc` or by setting `export CC=gcc`.
:::

## How Tinoc Compiles Your Code

When you run `tinoc run` or `tinoc build`, two fast steps happen:

1. **Front end:** Tinoc lexes, parses, type-checks, and generates C code.
2. **C compiler:** Your system C compiler (`clang`, `gcc`, or `$CC`) builds the native executable.

Because Tinoc emits readable C, you can inspect the generated C at any time with `tinoc emit file.tnc` or `tinoc build --keep-c`.

## Core CLI Commands

You only need a few commands to work with Tinoc every day:

| Command | What it does |
| :--- | :--- |
| `tinoc --version` | Prints the compiler version (`tinoc beta-v1.0-p1`) |
| `tinoc new <name>` | Creates a new project folder with `tinoc.tncc` and `src/main.tnc` |
| `tinoc run [file]` | Compiles and runs a file or the current project |
| `tinoc build [file]` | Compiles a binary without running it (`--debug`, `--release`, `--fast`) |
| `tinoc check [file]` | Checks syntax and types fast without calling the C compiler |
| `tinoc fmt [paths]` | Formats `.tnc` files (`--style modern` or `--style classic`) |
| `tinoc test [path]` | Runs `#test` procedures |

:::tip[Pro Tip]
Run `tinoc check` while you edit. It skips C compilation, so you get type errors in a few milliseconds.
:::

## Comments and Doc Comments

Tinoc has regular comments for notes and doc comments (`//!` and `///`) that the language server (`tinoc lsp`) shows on hover.

**Listing 1.2: Comments and Doc Comments (`code/ch01/02_comments_and_docs.tnc`)**

```tinoc
//! A small demo of Tinoc comments and doc comments.

import std.io;

/// Returns double the given integer.
proc double_val(x: i32): i32 {
    /* Tinoc supports nested block comments:
       /* inner comment works fine here */
    */
    return x * 2;
}

proc main(): i32 {
    // Single-line comment
    let result = double_val(21);
    io.printlnf("double_val(21) = {}", result);
    return 0;
}
```

Expected output:

```text
double_val(21) = 42
```

Notice two handy rules:

- Block comments `/* ... */` can nest inside each other, so commenting out a chunk of code that already has a block comment will not break your build.
- `///` doc comments must sit directly above a declaration with no blank line in between.

:::note[Try It Yourself]
1. Run `tinoc --version` and `tinoc --help` in your terminal to see all flags.
2. Edit `code/ch01/01_hello.tnc` to print your name and today's year using `io.printlnf`.
3. Run `tinoc emit code/ch01/01_hello.tnc` and look at the C code Tinoc generates for `main`.
4. Run `tinoc new my_first_app`, enter the folder, and run `tinoc run`.
:::
