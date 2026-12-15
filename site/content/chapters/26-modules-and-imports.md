+++
title = "26. Modules, Imports, and Visibility"
description = "Split a growing Tinoc program across multiple files using imports, relative groups, : self, pkg-root paths, re-exports, and visibility rules."
weight = 26

[extra]
part = 6
part_label = "Part VI · Projects, Stdlib, Tooling & C Interop"
short_label = "26. Modules, Imports, and Visibility"
+++
{% raw %}
# Chapter 26: Modules, Imports, and Visibility

So far, every program in this book lived inside one `.tnc` file. That works great for small scripts and learning exercises, but real software grows fast. Once a file passes a few hundred lines, scrolling up and down to find a struct or a procedure slows everyone down.

In Tinoc, **every `.tnc` file is a module**. You split your program into focused files, mark the parts other files are allowed to use with `pub` or `pkg`, and pull them in with `import`. In this chapter, we cover every import form Tinoc supports, directory modules, visibility isolation across packages, and re-export facades.

## One File, One Module (and Directory Modules)

You do not need a special `module foo;` header at the top of a file. The file's path on disk *is* its module path:

- A regular file like `std/io.tnc` is imported as `import std.io;`.
- A **directory module** puts its entry file at `<dir>/mod.tnc` (for example, `std/collections/mod.tnc` or `src/parser/mod.tnc`), so callers simply write `import std.collections;` or `import .parser;`.
- The full standard library facade `std/mod.tnc` lets you write `import std;`, `import std as s;`, or `import std : io, math, Vec, String;`. Tinoc **lazily prunes** unused C links, so `import std;` never links `-lm` unless you actually call a C math function like `std.math.sqrt`.

Here is every path root Tinoc resolves:

| Import path | Where Tinoc looks |
|---|---|
| `import std;` / `import std.io;` | Standard library (`$TINOC_STD/mod.tnc`, `$TINOC_STD/io.tnc`) |
| `import pkg;` / `import pkg.math.vec;` | Current package's `pkg_root` (`src/`) from any subfolder depth |
| `import math.vec;` | Project root (`src/math/vec.tnc`) or external dependency `math` in `tinoc.tncc` |
| `import .mod_team;` | Same directory as the current file (`./mod_team.tnc` or `./mod_team/mod.tnc`) |
| `import ..shared.config;` | Parent directory (`../shared/config.tnc`) |

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

Already know C, Go, or Rust? Unlike C `#include`, Tinoc does not copy-paste raw text into your file, so you never need `#pragma once` or include guards. Each module is parsed and type-checked once, diamond imports share exact type identity, repeated identical imports are idempotent, and circular import cycles (`a -> b -> a`) are rejected with a clear diagnostic.

</div>
</aside>

## Visibility: Private, `pkg`, and `pub`

By default, **everything inside a module is private** — structs, enums, constants, type aliases, globals, and procedures. Other files cannot see them unless you opt in with a visibility modifier:

| Modifier | Who can see it? |
|---|---|
| *(none)* | Only the file where it is declared (module-private) |
| `pkg` | Any file sharing the same `PackageId` (the current `tinoc.tncc` package, or the local folder tree when standalone). Separate dependencies and sibling workspace packages do **not** share `pkg` visibility. |
| `pub` | Any file anywhere, including external packages |

All declarations (`struct`, `enum`, `const`, `type`, `proc`, Associated Procedures, and Receiver Procedures) support `pub` and `pkg`. Struct fields follow the exact same rule: if a `pub struct` has private fields, callers outside that module cannot read or construct them directly — they must use your `pub` Associated Procedures and Receiver Procedures (see [Chapter 10](/chapters/10-methods-and-fn-pointers/)).

**Listing 26.1: Library module with private, `pkg`, and `pub` symbols (`code/ch26/mod_team.tnc`)**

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

Look at `io.printlnf` inside `print_badge`. We first met string formatting in [Chapter 13](/chapters/13-strings-bytes-and-utf8/) and compile-time reflection in [Chapter 22](/chapters/22-comptime-variadics-reflection/). `io.printlnf` replaces `{}` placeholders in order and formats strings, numbers, booleans, slices, and structs automatically.

Because `mod_team.tnc` has no `main` procedure, verify it with `tinoc check`:

```text
tinoc[CHECK]: code/ch26/mod_team.tnc
  ╭─[ lex 2.56 ms · parse 2.93 ms · sema 3.08 ms ]
  ╰─ ok    8.57 ms
```

## Every Import Style in Tinoc

Tinoc supports six composable import forms (and grouped blocks accept an optional trailing `;` after `}`):

1. **Qualified import**: `import std.io;` — use as `io.printlnf(...)`.
2. **Aliased import (`as`)**: `import .mod_team as team;` — use as `team.Member`.
3. **Selective import (`:`)**: `import .mod_team : Member, print_badge as show_badge;` — brings only named items into scope, with optional per-item renaming.
4. **Namespace + selective (`: self` / `: self as alias`)**: `import std.io : self as io_ns, STDOUT_FD;` — binds *both* the module namespace and specific items in one line.
5. **Wildcard import (`.*`)**: `import std.option.*;` — brings all public symbols into scope (best reserved for tiny prelude-like modules).
6. **Grouped block import**: works on `std`, `pkg`, and relative roots (`.`, `..`, `.sub`), supporting aliases, `: self`, selective items, and globs inside the same block:
   ```tinoc
   import . {
       mod_team as team;
       mod_facade : self as facade, SecretBadge;
   }
   ```

**Listing 26.2: Grouped, wildcard, and aliased imports (`code/ch26/01_import_styles.tnc`)**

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

**Listing 26.3: Selective renaming and `pkg` visibility (`code/ch26/02_selective_and_visibility.tnc`)**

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

## Re-Export Facades, `: self`, and Relative Grouped Imports

As a library grows, split internal code into focused files while exposing a clean facade using `pub import` and `pkg import`. Notice how `mod_facade.tnc` also hides `clearance` as a private field on `SecretBadge`:

**Listing 26.4: Public facade module with private struct field (`code/ch26/mod_facade.tnc`)**

```tinoc
// Public facade module: re-exports selected items from mod_team
pub import .mod_team : self, Member, print_badge;
pkg import .mod_team : team_tag;

pub struct SecretBadge {
    pub owner: str;
    clearance: i32; // private field: only mod_facade can read/write it
}

pub proc SecretBadge.create(owner: str, level: i32): SecretBadge {
    return SecretBadge { .owner = owner, .clearance = level };
}

pub proc (b: SecretBadge) is_lead(): bool {
    return b.clearance >= 3;
}
```

**Listing 26.5: Relative grouped block, `: self`, and full `std` facade (`code/ch26/03_self_and_relative_groups.tnc`)**

```tinoc
// Relative grouped import, `: self` namespace+symbol import, and full `std` facade
import std as s;
import std.io : self as io_ns, STDOUT_FD;
import . {
    mod_team as team;
    mod_facade : self as facade, SecretBadge;
}

proc main(): i32 {
    let badge: SecretBadge = SecretBadge.create("Prathmesh", 4);
    let yash_m: team.Member = .{ .name = "Yash", .role = "Compiler", .points = 94 };

    io_ns.fprintlnf(STDOUT_FD, "Lead check for {}: {}", badge.owner, badge.is_lead());
    s.io.printlnf("Facade tag: {}", facade.team_tag());
    facade.print_badge(yash_m);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch26/03_self_and_relative_groups.tnc
  ╭─[ debug · builtin ]
  ├─ front   14.20 ms  lex · parse · sema · codegen
  ├─ cc       2.35 ms  <jit>
  ╰─ ok      16.55 ms
Lead check for Prathmesh: true
Facade tag: TINOC-CORE
[TINOC-CORE] Yash — Compiler (94 pts)
```

**Listing 26.6: Consuming re-exported symbols through a facade (`code/ch26/04_reexport_facade.tnc`)**

```tinoc
import std.io;
// Consumers import only the facade without touching mod_team directly
import .mod_facade : Member, print_badge;

proc main(): i32 {
    let avi: Member = .{ .name = "Avi", .role = "Release Lead", .points = 96 };
    io.println("Using re-exported symbols from mod_facade:");
    print_badge(avi);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch26/04_reexport_facade.tnc
  ╭─[ debug · builtin ]
  ├─ front   14.86 ms  lex · parse · sema · codegen
  ├─ cc       2.15 ms  <jit>
  ╰─ ok      17.01 ms
Using re-exported symbols from mod_facade:
[TINOC-CORE] Avi — Release Lead (96 pts)
```

We will see how `src/mod.tnc` and `import pkg.*` scale across multi-package projects in [Chapter 27](/chapters/27-packages-tncc-and-workspaces/).

## Common Compile-Time Mistakes: Private Symbols and Private Fields

**Listing 26.7: Calling a private procedure across modules (`code/ch26/fail_01_private_symbol.tnc`)**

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

Compiler error:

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

**Listing 26.8: Reading a private field on a `pub struct` (`code/ch26/fail_02_private_field.tnc`)**

```tinoc
import std.io;
import .mod_facade : SecretBadge;

proc main(): i32 {
    let b: SecretBadge = SecretBadge.create("Prathmesh", 4);
    // Error: 'clearance' is a private field on SecretBadge
    io.printlnf("clearance = {}", b.clearance);
    return 0;
}
```

Compiler error:

```text
error[SEMA]: field 'clearance' of struct 'SecretBadge' is private
  ╭─[ code/ch26/fail_02_private_field.tnc:7:35 ]
  │
6 │     // Error: 'clearance' is a private field on SecretBadge
7 │     io.printlnf("clearance = {}", b.clearance);
  │                                   ^^^^^^^^^^^ inaccessible struct field
8 │     return 0;
  │
  ╰─ help:     mark the field 'pub' in the struct definition to expose it
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Keep helper procedures and invariant-sensitive struct fields private by default. Expose only the small `pub` surface other modules truly need so you can refactor internals freely without breaking callers.

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Add a new `pub proc greet_member(m: Member): void` to `mod_team.tnc` that uses `io.printlnf` to print `"Welcome, {} ({})!"`.
2. In `01_import_styles.tnc`, change the alias `team` to `roster` and update every reference so it compiles and runs cleanly.
3. Rewrite `02_selective_and_visibility.tnc` using a grouped `import std { ... }` block that also imports `math : min`.
4. Add a `pub` Receiver Procedure `(b: SecretBadge) level_label(): str` to `mod_facade.tnc` returning `"Lead"` when `clearance >= 3` and `"Member"` otherwise.

**Practice**

5. Create a sibling module `mod_grades.tnc` with a private helper `clamp_grade(n: i32): i32` and a `pub proc letter_grade(score: i32): str` returning `"A"`, `"B"`, `"C"`, or `"F"`.
6. Import `mod_grades.tnc` using `: self as grades, letter_grade as to_letter` and print letter grades for Prathmesh (95), Yash (88), and Avi (91) with `io.printlnf`.
7. Add a `pkg const MAX_TEAM_SIZE: usize = 8;` to `mod_team.tnc` and print it from `02_selective_and_visibility.tnc`.
8. Test circular import detection: create two tiny files `cyc_a.tnc` and `cyc_b.tnc` that import each other, run `tinoc check cyc_a.tnc`, and inspect the cycle diagnostic.

**Build It**

9. Create a three-file module tree: `mod_math.tnc`, `mod_stats.tnc` (which imports `.mod_math`), and `main_report.tnc` (which imports `.mod_stats`). Compute mean and max of a slice of scores.
10. Convert `mod_facade.tnc` into a directory module `team_kit/mod.tnc` that re-exports `Member` and `print_badge`, and import it with `import .team_kit;`.
11. Build a `mod_logger.tnc` module with `pub enum LogLevel { Info, Warn, Error }` and `pub proc log(level: LogLevel, msg: str): void` formatted with `io.printlnf`.

**Challenge**

12. Refactor a multi-struct example from [Chapter 14](/chapters/14-structs-and-data-layout/) into two modules: `mod_model.tnc` (data + Associated/Receiver Procedures) and `app.tnc` (entry point), keeping all validation helpers private.
13. Design a `mod_config.tnc` where `Config` has private fields, a `pub proc Config.default(): Config` Associated Procedure, and `pub` Receiver Procedures to read and update settings safely without exposing raw fields.

</div>
</aside>
{% endraw %}
