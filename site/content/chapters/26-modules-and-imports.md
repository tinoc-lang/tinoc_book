+++
title = "Chapter 26: Modules, Imports, and Visibility"
description = "Split a growing Tinoc program across multiple files using imports, aliases, re-exports, and visibility rules."
weight = 26

[extra]
part = 6
part_label = "Part VI · Projects, Stdlib, Tooling & C Interop"
short_label = "26. Modules, Imports, and Visibility"
+++
{% raw %}
# Chapter 26: Modules, Imports, and Visibility

So far, every program in this book lived inside one `.tnc` file. That works great for small scripts and learning exercises, but real software grows fast. Once a file passes a few hundred lines, scrolling up and down to find a struct or a procedure slows everyone down.

In Tinoc, **every `.tnc` file is a module**. You split your program into focused files, mark the parts other files are allowed to use with `pub` or `pkg`, and pull them in with `import`. In this chapter, we will look at every import form Tinoc supports, how visibility protects your internal helpers, and how to re-export symbols cleanly.

## One File, One Module

You do not need a special `module foo;` header at the top of a file. The file's path on disk *is* its module path:

- `std/io.tnc` is imported as `import std.io;`
- `mod_team.tnc` sitting in the same folder is imported as `import .mod_team;`
- `shared/config.tnc` sitting in the parent folder is imported as `import ..shared.config;`

Notice the leading dots for relative imports:

| Import path | Where Tinoc looks |
|---|---|
| `import std.io;` | Standard library (`$TINOC_STD/io.tnc`) |
| `import math.vec;` | Project root (`src/math/vec.tnc`) or dependency `math` |
| `import .mod_team;` | Same directory as the current file (`./mod_team.tnc`) |
| `import ..shared.config;` | Parent directory (`../shared/config.tnc`) |

<aside class="callout callout-note">
<div class="callout-title">Note</div>
<div class="callout-body">

Already know C, Go, or Rust? Unlike C `#include`, Tinoc does not copy-paste raw text into your file, so you never need `#pragma once` or include guards. Each module is parsed and type-checked once, and circular imports are caught cleanly.

</div>
</aside>

## Visibility: Private, `pkg`, and `pub`

By default, **everything inside a module is private** — structs, enums, constants, globals, and procedures. Other files cannot see them unless you opt in with a visibility modifier:

| Modifier | Who can see it? |
|---|---|
| *(none)* | Only the file where it is declared (module-private) |
| `pkg` | Any file inside the same package or folder |
| `pub` | Any file anywhere, including external packages |

Struct fields follow the same rule. If a `pub struct` has `pub` fields, callers can read and construct them directly. If a field has no `pub`, only the defining module can touch it, so callers go through your Associated Procedures and Receiver Procedures (see [Chapter 10](/chapters/10-methods-and-fn-pointers/)).

Let us create a small library module `code/ch26/mod_team.tnc` with all three visibility levels:

```tinoc
import std.io;

pub struct Member {
    pub name: str;
    pub role: str;
    pub points: i32;
}

// Private helper: only visible inside mod_team.tnc
proc secret_pin(): i32 {
    return 4242;
}

// Package-visible helper: visible to files in the same package/folder
pkg proc team_tag(): str {
    return "TINOC-CORE";
}

// Public procedure: visible to any importer
pub proc print_badge(m: Member): void {
    io.printlnf("[{}] {} — {} ({} pts)", team_tag(), m.name, m.role, m.points);
}

pub proc verify_pin(guess: i32): bool {
    return guess == secret_pin();
}
```

Look at `io.printlnf` inside `print_badge`. We first met string formatting in [Chapter 13](/chapters/13-strings-bytes-and-utf8/) and compile-time reflection in [Chapter 22](/chapters/22-comptime-variadics-reflection/). `io.printlnf` uses `{}` placeholders in order and formats strings, numbers, booleans, slices, and even structs automatically — no `%d` or `%s` format bugs to worry about.

Because `mod_team.tnc` has no `main` procedure, you verify it with `tinoc check`:

```text
tinoc[CHECK]: code/ch26/mod_team.tnc
  ╭─[ lex 2.56 ms · parse 2.93 ms · sema 3.08 ms ]
  ╰─ ok    8.57 ms
```

## Every Import Style in Tinoc

Tinoc gives you five clean ways to import symbols so your code stays readable without repeating long module names:

1. **Standard qualified import**: `import std.io;` — use as `io.println(...)`.
2. **Aliased import (`as`)**: `import .mod_team as team;` — use as `team.Member` and `team.print_badge(...)`.
3. **Selective import (`:`)**: `import .mod_team : Member, print_badge as show_badge;` — brings only the named items into scope, with optional per-item renaming.
4. **Wildcard import (`.*`)**: `import std.option.*;` — brings all public symbols from a module into scope (best reserved for tiny prelude-like modules such as `std.option`).
5. **Grouped block import**: `import std { io; math : max, clamp; }` — pulls several modules from the same root in one neat block.

Let us see grouped imports, wildcard imports, and aliases working together in `code/ch26/01_import_styles.tnc`:

```tinoc
// Grouped std imports with alias and selective items
import std {
    io;
    math : max, clamp;
}
import std.option.*;
import .mod_team as team;

proc main(): i32 {
    let lead: team.Member = .{ .name = "Prathmesh", .role = "Compiler Lead", .points = 95 };
    let dev1: team.Member = .{ .name = "Yash", .role = "Stdlib Author", .points = 88 };
    let dev2: team.Member = .{ .name = "Avi", .role = "Tooling Dev", .points = 91 };

    team.print_badge(lead);
    team.print_badge(dev1);
    team.print_badge(dev2);

    let top_score: i32 = max(lead.points, max(dev1.points, dev2.points));
    let capped: i32 = clamp(top_score + 10, 0, 100);
    let badge_ok: Option(bool) = Option(bool).some(team.verify_pin(4242));

    io.printlnf("Top score: {} (capped: {})", top_score, capped);
    io.printlnf("Pin verified: {}", badge_ok.unwrap_or(false));
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch26/01_import_styles.tnc
  ╭─[ debug · builtin ]
  ├─ front   11.54 ms  lex · parse · sema · codegen
  ├─ cc       2.31 ms  <jit>
  ╰─ ok      13.85 ms
[TINOC-CORE] Prathmesh — Compiler Lead (95 pts)
[TINOC-CORE] Yash — Stdlib Author (88 pts)
[TINOC-CORE] Avi — Tooling Dev (91 pts)
Top score: 95 (capped: 100)
Pin verified: true
```

Now look at selective imports with renaming and `pkg`-visible access in `code/ch26/02_selective_and_visibility.tnc`. Because `02_selective_and_visibility.tnc` sits in the same folder/package as `mod_team.tnc`, it can import `team_tag` even though `team_tag` is `pkg` instead of `pub`:

```tinoc
import std.io;
import .mod_team : Member, print_badge as show_badge, team_tag;

proc main(): i32 {
    let squad: [3]Member = [
        Member { .name = "Prathmesh", .role = "Maintainer", .points = 100 },
        Member { .name = "Yash",      .role = "Systems",    .points = 92 },
        Member { .name = "Avi",       .role = "Testing",    .points = 89 },
    ];

    io.printlnf("Active package tag: {}", team_tag());
    for squad -> m {
        show_badge(m);
    }
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch26/02_selective_and_visibility.tnc
  ╭─[ debug · builtin ]
  ├─ front   10.08 ms  lex · parse · sema · codegen
  ├─ cc       2.18 ms  <jit>
  ╰─ ok      12.26 ms
Active package tag: TINOC-CORE
[TINOC-CORE] Prathmesh — Maintainer (100 pts)
[TINOC-CORE] Yash — Systems (92 pts)
[TINOC-CORE] Avi — Testing (89 pts)
```

## Re-Exporting Symbols (`pub import` and `pkg import`)

As a library grows, you often split its code into internal files like `src/parser.tnc` and `src/lexer.tnc`, while keeping a clean public facade in `src/mod.tnc`. Instead of writing wrapper procedures, re-export symbols directly:

```tinoc
pub import .lexer : Token, tokenize;
pub import .parser : AstNode, parse;
pkg import .internal_debug;
```

Callers who write `import mylib;` can now use `mylib.Token` and `mylib.parse` without knowing how your internal files are organized. We will see this exact pattern inside multi-file projects in [Chapter 27](/chapters/27-packages-tncc-and-workspaces/).

## Common Compile-Time Mistake: Calling a Private Symbol

What happens if another file tries to call `secret_pin()` from `mod_team.tnc`? Let us check `code/ch26/fail_01_private_symbol.tnc`:

```tinoc
import std.io;
import .mod_team;

proc main(): i32 {
    // Error: secret_pin is private to mod_team.tnc
    let pin: i32 = mod_team.secret_pin();
    io.printlnf("pin = {}", pin);
    return 0;
}
```

Exact compiler diagnostic:

```text
error[SEMA]: symbol 'secret_pin' in module 'code/ch26/mod_team.tnc' is private
  ╭─[ code/ch26/fail_01_private_symbol.tnc:6:20 ]
  │
5 │     // Error: secret_pin is private to mod_team.tnc
6 │     let pin: i32 = mod_team.secret_pin();
  │                    ^^^^^^^^^^^^^^^^^^^ cannot access non-public symbol
7 │     io.printlnf("pin = {}", pin);
  │
  ╰─ help:     add 'pub' to make it visible across modules
```

<aside class="callout callout-pro-tip">
<div class="callout-title">Pro Tip</div>
<div class="callout-body">

Keep helper procedures private by default and expose only the small surface area other modules truly need. That way you can refactor internal helpers freely without breaking callers.

</div>
</aside>

<aside class="callout callout-try-it">
<div class="callout-title">Try It Yourself</div>
<div class="callout-body">

### Exercises

### Warm-Up
1. Add a new `pub proc greet_member(m: Member): void` to `mod_team.tnc` that uses `io.printlnf` to print `"Welcome, {} ({})!"`.
2. In `01_import_styles.tnc`, change the alias `team` to `roster` and update every reference so it compiles and runs cleanly.
3. Rewrite `02_selective_and_visibility.tnc` using a grouped `import std { ... }` block that also imports `math : min`.
4. Predict what happens if you remove `pub` from `name` inside `Member` in `mod_team.tnc`, then verify with `tinoc check`.

### Practice
5. Create a sibling module `mod_grades.tnc` with a private helper `clamp_grade(n: i32): i32` and a `pub proc letter_grade(score: i32): str` returning `"A"`, `"B"`, `"C"`, or `"F"`.
6. Import `mod_grades.tnc` selectively with a renamed symbol (`letter_grade as to_letter`) and print letter grades for Prathmesh (95), Yash (88), and Avi (91) using `io.printlnf`.
7. Add a `pkg const MAX_TEAM_SIZE: usize = 8;` to `mod_team.tnc` and print it from `02_selective_and_visibility.tnc`.
8. Write a `fail_` file that tries to read a private field on a `pub struct` from another module and inspect the exact compiler error.

### Build It
9. Create a three-file mini-module tree: `mod_math.tnc`, `mod_stats.tnc` (which imports `.mod_math`), and `main_report.tnc` (which imports `.mod_stats`). Compute mean and max of a slice of scores.
10. Add a facade module `mod_kit.tnc` that uses `pub import` to re-export `Member` and `print_badge` from `mod_team.tnc` so a caller only needs `import .mod_kit;`.
11. Build a `mod_logger.tnc` module with a `pub enum LogLevel { Info, Warn, Error }` and `pub proc log(level: LogLevel, msg: str): void` formatted with `io.printlnf`.

### Challenge
12. Refactor an earlier multi-struct example from [Chapter 14](/chapters/14-structs-and-data-layout/) into two modules: `mod_model.tnc` (data + Associated/Receiver Procedures) and `app.tnc` (entry point). Keep all validation helpers private.
13. Design a small `mod_config.tnc` where `Config` has private fields, a `pub proc Config.default(): Config` Associated Procedure, and `pub` Receiver Procedures to read and update settings safely without exposing raw fields.

</div>
</aside>
{% endraw %}
