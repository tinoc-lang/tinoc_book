+++
title = "Appendix C: CLI, tinoc.tncc, and Build Reference"
description = "Every tinoc subcommand, build flag, C backend priority rule, tinoc.tncc schema field, tinoc.lock format, and environment variable."
weight = 103

[extra]
part = 8
part_label = "Appendices · Complete Tinoc Reference"
short_label = "Appendix C: CLI, tinoc.tncc, and Build Reference"
+++
{% raw %}
# Appendix C: CLI, `tinoc.tncc`, and Build Reference

Tinoc ships as a single executable (`tinoc`) that combines the compiler, JIT runner, test runner, formatter, language server, and package manager.

## `tinoc` Subcommands

```text
usage: tinoc <command> [path] [flags]
```

| Command | What it does |
| :--- | :--- |
| `tinoc new <name> [--bin\|--lib]` | Create a new project folder with `tinoc.tncc` and `src/` |
| `tinoc init [--bin\|--lib]` | Initialize `tinoc.tncc` in the current directory |
| `tinoc pkg <add\|remove\|update\|sync\|list>` | Manage local, workspace, and Git dependencies + `tinoc.lock` |
| `tinoc build [file]` | Compile a project or single `.tnc` file to a native binary |
| `tinoc run [file] [-- args]` | Build (or JIT via builtin `libtcc`) and execute immediately |
| `tinoc test [path] [--filter <str>] [--all]` | Discover and run `#test` procedures |
| `tinoc check [file]` | Lex, parse, and type-check only (no C compile) |
| `tinoc emit [file] [-o out.c]` | Emit generated C11/C23 source file |
| `tinoc fmt [paths] [--check\|--stdin]` | Format `.tnc` files (`modern` or `classic` style) |
| `tinoc lsp` | Start the Tinoc Language Server over stdio |
| `tinoc clean [--all]` | Remove `tinoc-out/` (and `.tinoc/` cache with `--all`) |
| `tinoc -e "<code>"` | Emit generated C11 for an inline snippet |

## Flags Reference

### Build Flags

| Flag | Description |
| :--- | :--- |
| `-o, --out <path>` | Output binary or emitted C file path |
| `--debug` | Unoptimized build with debug info (default) |
| `--release` | Optimized build (`-O2 -DNDEBUG`) |
| `--fast` | Maximum optimization (`-O3 -DNDEBUG`) |
| `--c11` / `--c23` | Select generated C standard (`c11` is default) |
| `--cc <compiler>` | Override C backend (`builtin`, `gcc`, `clang`, `tcc`, or path) |
| `-std=<path>` | Explicit standard library path (overrides `$TINOC_STD`) |
| `--keep-c` | Write the generated `.c` file next to the output binary |
| `--no-cache` | Bypass `.tinoc/` incremental cache |
| `--offline` | Refuse network fetches for missing Git dependencies |

### Command & General Flags

| Flag | Description |
| :--- | :--- |
| `--bin` / `--lib` | Project kind for `tinoc new` / `tinoc init` |
| `--name <name>` | Override package name in `tinoc new` / `tinoc init` |
| `--force` | Overwrite existing files in `tinoc new` / `tinoc init` |
| `--style <mode>` | Formatter/LSP style: `modern` (default) or `classic` |
| `--check` / `--stdin` | `fmt`: verify formatting (CI mode) or read/write stdio |
| `--filter <str>` | `test`: run only `#test` names containing `<str>` |
| `--all` | `test`: include imported modules; `clean`: also wipe `.tinoc/` |
| `-v, --verbose` | Print exact C backend command and per-stage timings |
| `-q, --quiet` | Suppress non-error status output |
| `-V, --version` | Print compiler version (`tinoc beta-v1.0-p1`) |
| `-h, --help` | Show CLI help |

## C Backend Priority and Environment Variables

When choosing how to compile or run generated C code, Tinoc checks sources in strict order:

1. **`--cc <compiler>` CLI flag** (highest priority)
2. **`CC` environment variable** (for example `CC=gcc` or `CC=clang`)
3. **Default backend:** For `--debug` `tinoc run`, Tinoc uses its **builtin `libtcc`** JIT engine for instant startup; for `--release` / `--fast` or `tinoc build`, it invokes the system C compiler (`clang`/`gcc`/`cc`).

### Environment Variables

| Variable | Effect |
| :--- | :--- |
| `TINOC_STD` | Path to the `std/` directory (overridden by `-std=<path>`) |
| `CC` | Default C compiler backend (overridden by `--cc`) |
| `NO_COLOR` | Disables ANSI colors in compiler diagnostics and terminal output |

## Complete `tinoc.tncc` Manifest Schema

`tinoc.tncc` uses Tinoc's JSONC-like config format: comments (`//`, `/* ... */`), bare keys, and trailing commas are all valid. Tinoc auto-discovers `tinoc.tncc` upward from the current directory, and CLI flags always override config fields.

```jsonc
{
    package: {
        name: "my_app",
        version: "0.1.0",
        min_tinoc_version: "beta-v1.0-p1",
        fingerprint: "0x1a2b3c4d5e6f7a8b",
        kind: "bin",              // "bin" | "lib" | "workspace"
        entry: "src/main.tnc",
    },

    build: {
        c_std: "c11",             // "c11" (default) | "c23"
        out_dir: "tinoc-out",
        links: [],                // e.g. ["m", "sqlite3"]
        c_flags: [],              // extra flags passed to the C backend
    },

    fmt: {
        style: "modern",          // "modern" | "classic"
        ignore: ["tinoc-out", ".tinoc"],
    },

    deps: {
        // Local dependency:
        // math_lib: { path: "../math_lib" },
        // Git dependency (pinned in tinoc.lock):
        // json: { git: "https://example.com/tinoc-json.git", tag: "v0.1.0" },
    },

    // For kind: "workspace":
    // workspace: {
    //     members: ["crates/core", "crates/cli"],
    // },
}
```

## `tinoc.lock` Lockfile

Whenever you add or update Git dependencies (`tinoc pkg add ... --git ...`, `tinoc pkg update`, `tinoc pkg sync`), Tinoc writes a deterministic **`tinoc.lock`** file next to `tinoc.tncc` pinning each dependency's exact Git commit hash and resolved source. Commit `tinoc.lock` to version control for applications so every teammate and CI runner builds the exact same code.
{% endraw %}
