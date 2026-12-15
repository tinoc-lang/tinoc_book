+++
title = "1. Welcome to Tinoc"
description = "Learn what a compiler does, install Tinoc with its builtin libtcc backend, and run your first program."
weight = 1

[extra]
part = 1
part_label = "Part I · Getting Started & First Programs"
short_label = "1. Welcome to Tinoc"
+++
{% raw %}
# Chapter 1: Welcome to Tinoc

Welcome to **Tinoc**. This book is written for both **complete beginners** (even if this is your very first programming language) and **experienced programmers** coming from C, C++, Go, Rust, or Python.

If you are brand new to coding, do not worry if a word sounds unfamiliar at first. Every time we use a feature that belongs to a later chapter, we will tell you and give you a link so you can jump there whenever you want.

## What Is a Programming Language and a Compiler?

Computers only understand raw numbers (ones and zeros called **machine code**). Humans find it much easier to read and write structured text called **source code**.

A **compiler** is a program that reads your source code (files ending in `.tnc`), checks it for mistakes, and turns it into a fast native program your computer can run directly.

Tinoc is a **procedural systems language** built around four ideas:

- **Meaningful:** Every piece of syntax has one clear job.
- **Accurate:** Nothing happens behind your back (no hidden memory allocations or silent type tricks).
- **Small:** The whole language fits in your head.
- **Performance:** Your code compiles to clean C11 (or C23) and then to native machine code.

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

**Already know C, C++, Go, or Rust?** Tinoc uses `proc` instead of `fn`, `let`/`mut` for variables, `and`/`or` instead of `&&`/`||`, `switch` instead of `match`, and explicit allocators. You can also jump to [Appendix D](/chapters/appendix-d-coming-from-other-languages/) for a quick cheatsheet.

</div>
</aside>

## Builtin C Compiler (`libtcc`) vs. `clang` / `gcc`

Most C-based languages make you install a big C compiler before you can run anything. Tinoc ships with a **builtin C compiler (`libtcc`, Tiny C Compiler)** inside the `tinoc` binary itself, and it is the **default** for debug runs.

Here is how Tinoc chooses a C backend when you run or build code:

- **Debug runs (`--debug`, the default):** Tinoc uses its **builtin `libtcc` compiler** automatically. For `tinoc run`, `libtcc` compiles and runs your code directly in memory via **JIT** (Just-In-Time execution). Because it runs straight from memory, **`libtcc` does not create a cached binary** on disk.
- **Optimized builds (`--release` and `--fast`):** Tinoc hands the generated C code to an optimizing C compiler like `clang` or `gcc` (`-O2 -DNDEBUG` for `--release`, `-O3 -DNDEBUG` for `--fast`).
- **Override order:** You can always override the backend with `--cc <compiler>` (for example `--cc gcc` or `--cc clang`), `build.cc` in `tinoc.tncc` ([Chapter 27](/chapters/27-packages-tncc-and-workspaces/)), `$TINOC_CC`, or `$CC`.

## Installing Tinoc

On **Linux, macOS, or Termux**:

```sh
git clone https://github.com/tinoc-lang/tinoc.git
cd tinoc
./install.sh          # builds and installs tinoc to ~/.tinoc
./install.sh --helix  # optional: configures Helix editor support
```

On **Windows (PowerShell)**:

```powershell
git clone https://github.com/tinoc-lang/tinoc.git
cd tinoc
.\install.ps1
```

Check that Tinoc is ready:

```sh
tinoc --version
```

You should see:

```text
tinoc beta-v1.0-p1
```

## Your First Tinoc Program

Let's run a real program right now. Create a file named `hello.tnc` (or use `code/ch01/01_hello.tnc` from this repo):

**Listing 1.1: Hello World (`code/ch01/01_hello.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    io.println("Hello, Tinoc!");
    io.printlnf("Welcome to Tinoc {}.", "beta-v1.0-p1");
    return 0;
}
```

Run it in your terminal:

```sh
tinoc run code/ch01/01_hello.tnc
```

Exact terminal output with the default builtin `libtcc` JIT backend:

```text
tinoc[RUN]: code/ch01/01_hello.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.47 ms  lex · parse · sema · codegen
  ├─ cc       2.15 ms  <jit>
  ╰─ ok      11.62 ms
Hello, Tinoc!
Welcome to Tinoc beta-v1.0-p1.
```

Look closely at those two parts of the output:

1. **The Tinoc build box (`tinoc[RUN]`):** Shows the build mode (`debug`), the C backend (`builtin`), how many milliseconds the Tinoc front end took (`lex · parse · sema · codegen`), how long the backend took (`<jit>` in memory for `libtcc`), and the total time (`ok`).
2. **Your program output:** The last two lines (`Hello, Tinoc!` and `Welcome to Tinoc beta-v1.0-p1.`) are printed by your code.

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

**JIT vs. External C Compiler Cache:** Because `libtcc` runs in memory via JIT, it never writes a cached binary to `.tinoc/bin/`. When you use an external C compiler (`--cc gcc` or `--cc clang`), Tinoc writes the compiled binary to `.tinoc/bin/` and reuses that cache on unchanged runs (pass `--no-cache` to force a fresh compile).

</div>
</aside>

### Line-by-Line Walkthrough

- `import std.io;` loads the standard input/output module under the short name `io`. We will cover modules and imports in full in [Chapter 26](/chapters/26-modules-and-imports/).
- `proc main(): i32 { ... }` defines a **procedure** named `main`. Every executable Tinoc program starts running inside `main`. We will learn how to write our own procedures in [Chapter 8](/chapters/08-procedures-and-scope/).
- `: i32` says `main` returns a 32-bit signed integer ([Chapter 2](/chapters/02-bytes-memory-and-types/)).
- `io.println(...)` prints text to the screen and moves to a new line. `io.printlnf(...)` replaces each `{}` with the next value. We will explore console I/O in [Chapter 5](/chapters/05-comments-formatting-and-io/).
- `return 0;` sends the exit code `0` back to the operating system.

## Exit Codes

When any command-line program finishes, it hands a small integer back to your shell:

- `0` means "everything worked."
- Any non-zero number (like `1` or `2`) means "something went wrong."

**Listing 1.2: Returning an Exit Code (`code/ch01/02_exit_code.tnc`)**

```tinoc
import std.io;

proc main(): i32 {
    io.println("Step 1: program started.");
    io.println("Step 2: everything worked.");
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch01/02_exit_code.tnc
  ╭─[ debug · builtin ]
  ├─ front    9.10 ms  lex · parse · sema · codegen
  ├─ cc       2.05 ms  <jit>
  ╰─ ok      11.15 ms
Step 1: program started.
Step 2: everything worked.
```

You can inspect the last exit code in Linux, macOS, or Termux by running `echo $?` right after `tinoc run`.

## Core CLI Commands

One `tinoc` binary gives you the compiler, runner, formatter, test runner, package manager, and language server:

| Command | What it does |
| :--- | :--- |
| `tinoc --version` | Prints the compiler version (`tinoc beta-v1.0-p1`) |
| `tinoc --help` | Shows all commands and flags |
| `tinoc new <name>` | Creates a new project folder with `tinoc.tncc` and `src/main.tnc` |
| `tinoc init` | Adds `tinoc.tncc` to your current folder |
| `tinoc run [file]` | Compiles (or JIT-runs with `libtcc`) and executes a file or project |
| `tinoc build [file]` | Compiles a native binary (`--debug`, `--release`, `--fast`) |
| `tinoc check [file]` | Checks syntax and types fast without calling the C backend |
| `tinoc emit [file]` | Prints or saves (`-o out.c`) the generated C11/C23 code |
| `tinoc fmt [paths]` | Formats `.tnc` files ([Chapter 5](/chapters/05-comments-formatting-and-io/)) |
| `tinoc test [path]` | Runs `#test` procedures ([Chapter 29](/chapters/29-testing-lsp-and-build-modes/)) |
| `tinoc pkg <subcmd>` | Manages project dependencies ([Chapter 27](/chapters/27-packages-tncc-and-workspaces/)) |
| `tinoc lsp` | Starts the editor language server ([Chapter 29](/chapters/29-testing-lsp-and-build-modes/)) |
| `tinoc clean` | Removes `tinoc-out/` (`--all` also clears `.tinoc/`) |

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Use `tinoc check file.tnc` while you edit. It skips C compilation and reports syntax or type mistakes in a few milliseconds.

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `tinoc --version` and `tinoc --help` and read the list of flags.
2. Run `tinoc run code/ch01/01_hello.tnc` and look at the `<jit>` line from the builtin `libtcc` backend.
3. Run `tinoc run --cc gcc code/ch01/01_hello.tnc` (or `--cc clang`) twice in a row and notice how the external compiler caches the binary in `.tinoc/bin/` on the second run.

**Practice**

4. Copy `code/ch01/01_hello.tnc` to a new file `intro.tnc` and print three lines: your name, your city, and why you are learning Tinoc.
5. Change `return 0;` in `code/ch01/02_exit_code.tnc` to `return 42;`, run it, and check `echo $?` in your shell.
6. Run `tinoc check code/ch01/01_hello.tnc`. Then delete one semicolon `;` on purpose, run `tinoc check` again, and read the error message.

**Build It**

7. Run `tinoc new my_first_app`, enter the folder (`cd my_first_app`), inspect `tinoc.tncc` and `src/main.tnc`, and run `tinoc run`.
8. Run `tinoc emit code/ch01/01_hello.tnc` and read the C code Tinoc generated for `main`.
9. Build a release binary with `tinoc build --release code/ch01/01_hello.tnc -o hello_bin` and run `./hello_bin`.

**Challenge**

10. Compare the `cc` timing of default `builtin` (`libtcc` JIT) against `--cc gcc` (or `--cc clang`) on `code/ch01/01_hello.tnc`.
11. Try passing `-q` (`tinoc run -q code/ch01/01_hello.tnc`) to see quiet mode hide the build box.
12. Create a tiny program that prints a 3-line ASCII box around your name using `io.println`.

</div>
</aside>
{% endraw %}
