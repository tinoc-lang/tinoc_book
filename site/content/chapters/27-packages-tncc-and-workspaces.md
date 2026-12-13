+++
title = "Chapter 27: Packages, tinoc.tncc, and Workspaces"
description = "Create binary and library projects, configure tinoc.tncc manifests, manage dependencies with tinoc pkg, and organize multi-package workspaces."
weight = 27

[extra]
part = 6
part_label = "Part VI · Projects, Stdlib, Tooling & C Interop"
short_label = "27. Packages, tinoc.tncc, and Workspaces"
+++
{% raw %}
# Chapter 27: Packages, `tinoc.tncc`, and Workspaces

Single files and sibling modules from [Chapter 26](/chapters/26-modules-and-imports/) get you surprisingly far, but once a project needs build flags, native C libraries, shared dependencies, or multiple binaries, you want a real project layout.

Tinoc ships with a built-in project manager right inside the `tinoc` binary. There is no separate build script to learn. Everything lives in one small, comment-friendly manifest file named `tinoc.tncc`.

## Creating a Project with `tinoc new` and `tinoc init`

To start a brand-new binary project in a fresh directory:

```sh
tinoc new studio_app
```

Tinoc creates a clean starter layout:

```text
studio_app/
├── tinoc.tncc
├── .gitignore
└── src/
    └── main.tnc
```

If you are creating a reusable library instead of an executable, pass `--lib`:

```sh
tinoc new core_math --lib
```

A library uses `src/mod.tnc` as its entry point instead of `src/main.tnc`. If you already have a folder and want to add a manifest to it, run `tinoc init` (or `tinoc init --lib --name custom_math`, and `--force` if you want to overwrite an existing `tinoc.tncc`).

When you run `tinoc build`, `tinoc run`, `tinoc test`, or `tinoc check` from anywhere inside your project tree, Tinoc automatically walks upward to find the nearest `tinoc.tncc`. Any flag you pass on the command line (such as `-o`, `--release`, or `--cc`) overrides the manifest for that run.

## Inside `tinoc.tncc`

Here is the exact manifest that `tinoc new demo_app` generates:

```tinoc
{
    // Project metadata (CLI flags always override values here)
    package: {
        name: "demo_app",
        version: "0.1.0",
        min_tinoc_version: "beta-v1.0-p1",
        fingerprint: "0xbf52b031a0c2a724",
        kind: "bin",              // "bin" | "lib" | "workspace"
        entry: "src/main.tnc",    // "src/mod.tnc" for libraries
    },

    // C backend & linker settings
    build: {
        c_std: "c11",             // "c11" (default, tcc/clang/gcc) | "c23"
        out_dir: "tinoc-out",     // compiled binaries go here
        links: [],                // native C libs, e.g. ["m", "pthread"]
        c_flags: [],              // extra flags passed to the C compiler
    },

    // Formatter & LSP defaults (`tinoc fmt`)
    fmt: {
        style: "modern",          // "modern" | "classic"
        ignore: ["tinoc-out", ".tinoc"],
    },

    // Test discovery directory (`tinoc test`)
    test: {
        dir: "tests",
    },

    // Local or git dependencies (`tinoc pkg`)
    deps: {},
}
```

Every section has one clear job:

| Section | Purpose |
|---|---|
| `package` | Package name, semver version, minimum Tinoc version, kind (`"bin"`, `"lib"`, `"workspace"`), and entry file |
| `build` | C standard (`"c11"` default or `"c23"`), output folder (`tinoc-out`), linked C libraries, and extra C flags |
| `fmt` | Formatter and LSP style (`"modern"` or `"classic"`) plus ignored directories |
| `test` | Directory scanned by `tinoc test` (covered in [Chapter 29](/chapters/29-testing-lsp-and-build-modes/)) |
| `deps` | Local path, workspace, or git dependencies managed by `tinoc pkg` |

<aside class="callout callout-pro-tip">
<div class="callout-title">Pro Tip</div>
<div class="callout-body">

`tinoc.tncc` is schema-validated before compilation starts. If you misspell a key like `entyr` instead of `entry`, Tinoc stops immediately with `unknown key 'entyr'` and suggests `did you mean 'entry'?`. Duplicate keys are also rejected right away.

</div>
</aside>

## Build Outputs and Cleaning

When you run `tinoc build` inside a project, binaries go into `tinoc-out/debug/<name>` (or `tinoc-out/release/<name>` with `--release`). Intermediate C files and build caches live in `.tinoc/` (remember from [Chapter 1](/chapters/01-welcome/) that the builtin `libtcc` JIT backend executes in memory without creating a cached binary, while ahead-of-time builds and external C compilers use `.tinoc/`).

Two clean commands keep your workspace tidy:

- `tinoc clean` deletes `tinoc-out/` while keeping your `.tinoc/` cache intact.
- `tinoc clean --all` deletes both `tinoc-out/` and `.tinoc/`.

## Reading Environment Configuration in `src/main.tnc`

Real CLI applications read runtime settings from environment variables or defaults cleanly. Here is a runnable entry point in `code/ch27/01_cli_args_and_config.tnc` using `std.os` (which we explore deeply in [Chapter 28](/chapters/28-files-os-time-and-terminal/)) and `io.printlnf`:

```tinoc
import std {
    io;
    os;
}

pub struct AppConfig {
    pub app_name: str;
    pub owner: str;
    pub mode: str;
}

pub proc AppConfig.from_env(): AppConfig {
    return AppConfig {
        .app_name = "tinoc-cli-demo",
        .owner    = os.env_or("TINOC_OWNER", "Prathmesh"),
        .mode     = os.env_or("TINOC_MODE", "debug"),
    };
}

proc (cfg: AppConfig) print_banner(): void {
    io.printlnf("App   : {}", cfg.app_name);
    io.printlnf("Owner : {}", cfg.owner);
    io.printlnf("Mode  : {}", cfg.mode);
}

proc main(): i32 {
    let cfg: AppConfig = AppConfig.from_env();
    cfg.print_banner();
    io.printlnf("Temp dir ready: {}", os.temp_dir());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch27/01_cli_args_and_config.tnc
  ╭─[ debug · builtin ]
  ├─ front   10.79 ms  lex · parse · sema · codegen
  ├─ cc       2.24 ms  <jit>
  ╰─ ok      13.03 ms
App   : tinoc-cli-demo
Owner : Prathmesh
Mode  : debug
Temp dir ready: /tmp
```

## Managing Dependencies with `tinoc pkg`

You rarely need to edit `deps: {}` by hand. The `tinoc pkg` subcommands update `tinoc.tncc` safely while preserving your comments:

| Command | What it does |
|---|---|
| `tinoc pkg add vec_lib --path ../vec_lib` | Adds (or updates) a local sibling library dependency |
| `tinoc pkg add core --workspace` | Links a member library from the enclosing workspace |
| `tinoc pkg list` | Lists all configured dependencies |
| `tinoc pkg remove vec_lib` | Removes a dependency cleanly |
| `tinoc pkg sync` / `tinoc pkg update` | Fetches or updates git dependencies (pass `--offline` to forbid network fetches) |

Once `vec_lib` is listed in `deps`, any file in your project simply writes `import vec_lib;` and calls its `pub` symbols directly.

## Multi-Package Workspaces

When a project grows into multiple libraries and executables — for example, Prathmesh maintains the workspace root, Yash owns `core_math`, and Avi builds `render_cli` — put a root `tinoc.tncc` at the top with `kind: "workspace"`:

```tinoc
{
    package: {
        name: "studio_ws",
        kind: "workspace",
    },
    workspace: {
        members: ["crates/core_math", "crates/render_cli"],
    },
}
```

Inside `crates/render_cli/`, running `tinoc pkg add core_math --workspace` wires `render_cli` straight to `crates/core_math` without hardcoding fragile relative paths.

Here is a runnable model of that workspace layout in `code/ch27/02_workspace_manifest_model.tnc`:

```tinoc
import std.io;

pub enum PackageKind {
    Bin,
    Lib,
    Workspace,
}

pub struct PackageInfo {
    pub name: str;
    pub version: str;
    pub author: str;
    pub kind: PackageKind;
}

proc (k: PackageKind) label(): str {
    switch k {
        .Bin       => return "bin";
        .Lib       => return "lib";
        .Workspace => return "workspace";
    }
}

proc (p: PackageInfo) describe(): void {
    io.printlnf("  {} v{} [{}] — maintainer: {}", p.name, p.version, p.kind.label(), p.author);
}

proc main(): i32 {
    let members: [3]PackageInfo = [
        PackageInfo { .name = "studio_ws",  .version = "0.1.0", .author = "Prathmesh", .kind = .Workspace },
        PackageInfo { .name = "core_math",  .version = "0.2.0", .author = "Yash",      .kind = .Lib },
        PackageInfo { .name = "render_cli", .version = "0.2.0", .author = "Avi",       .kind = .Bin },
    ];

    io.println("Workspace members:");
    for members -> pkg {
        pkg.describe();
    }
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch27/02_workspace_manifest_model.tnc
  ╭─[ debug · builtin ]
  ├─ front   10.17 ms  lex · parse · sema · codegen
  ├─ cc       2.15 ms  <jit>
  ╰─ ok      12.32 ms
Workspace members:
  studio_ws v0.1.0 [workspace] — maintainer: Prathmesh
  core_math v0.2.0 [lib] — maintainer: Yash
  render_cli v0.2.0 [bin] — maintainer: Avi
```

## Common Compile-Time Mistake: Importing an Undeclared Package

If you import a package name that is neither a `std` module, a local file, nor listed under `deps` in `tinoc.tncc`, Tinoc stops at the build stage. Look at `code/ch27/fail_01_missing_package.tnc`:

```tinoc
import std.io;
// Error: not a std module, local file, or dependency in tinoc.tncc
import missing_dep_pkg;

proc main(): i32 {
    io.printlnf("version = {}", missing_dep_pkg.version());
    return 0;
}
```

Exact compiler diagnostic:

```text
error[BUILD]: cannot open source file 'code/ch27/missing_dep_pkg.tnc'
  │
  ╰─ note:     No such file or directory
```

When you see this error for an external library, check `tinoc pkg list` and make sure the dependency name in `tinoc.tncc` matches your `import` statement.

<aside class="callout callout-try-it">
<div class="callout-title">Try It Yourself</div>
<div class="callout-body">

### Exercises

### Warm-Up
1. Run `tinoc new hello_ws` in a temporary folder, inspect the generated `tinoc.tncc` and `src/main.tnc`, and run `tinoc run` inside it.
2. Inside that project, run `tinoc build`, verify `tinoc-out/debug/hello_ws` exists, then run `tinoc clean` and check what remains.
3. Run `TINOC_OWNER=Yash TINOC_MODE=release tinoc run code/ch27/01_cli_args_and_config.tnc` and observe how `AppConfig.from_env()` picks up the environment variables.
4. Change `entyr` (intentional typo) inside a copy of `tinoc.tncc` and run `tinoc check` to see Tinoc's schema suggestion.

### Practice
5. Create a library project `greeter_lib` with `tinoc new greeter_lib --lib` that exports `pub proc welcome(name: str): void` using `io.printlnf`.
6. Create a sibling binary project `greeter_app`, run `tinoc pkg add greeter_lib --path ../greeter_lib`, and call `greeter_lib.welcome("Prathmesh")`.
7. Run `tinoc pkg list` inside `greeter_app`, then add a comment above `deps:` in `tinoc.tncc`, remove and re-add `greeter_lib`, and verify your comment stayed intact.
8. Add a `port: i32` field to `AppConfig` in `01_cli_args_and_config.tnc` and print it inside `print_banner()`.

### Build It
9. Build a two-member workspace (`packages/core_score` as `--lib` and `packages/cli_board` as `--bin`) linked via `tinoc pkg add core_score --workspace`.
10. Extend `PackageInfo` in `02_workspace_manifest_model.tnc` with a `pub is_public: bool` field and a Receiver Procedure `(p: PackageInfo) can_publish(): bool` that returns `true` for public `Bin` and `Lib` packages (not `Workspace`).
11. Write a shell one-liner that runs `tinoc check` and `tinoc fmt --check` across every member of your workspace.

### Challenge
12. Create a workspace with three packages: `types_lib` (shared structs), `calc_lib` (depends on `types_lib`), and `app_bin` (depends on both). Verify `tinoc build --release` compiles the whole dependency graph cleanly.
13. Write a small manifest validator in Tinoc that stores a slice of `PackageInfo` items and checks that no two packages share the same `name`, printing a clear diagnostic with `io.printlnf` if a duplicate is found.

</div>
</aside>
{% endraw %}
