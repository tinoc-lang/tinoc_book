+++
title = "Appendix C: CLI, tinoc.tncc, and Build Reference"
description = "Every tinoc subcommand, build flag, C backend priority rule, tinoc.tncc schema field, tinoc.lock format, and environment variable."
weight = 103

[extra]
part = 9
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
| `tinoc pkg <add\|remove\|update\|sync\|list\|tree\|vendor>` | Manage local, workspace, and Git dependencies, view trees, vendor offline, and update `tinoc.lock` |
| `tinoc target <list\|add\|remove\|dir>` | List, install, remove, or locate built-in Zig-free cross-compilation sysroots |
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
| `-j, --jobs <N>` | Run up to `N` parallel C compilation jobs (with `.tinoc/cache/v2`) |
| `--timings` | Print per-phase build timings (frontend, cache, C compile, link) |
| `--target <triple>` | Cross-compile for a target triple (e.g. `aarch64-linux-musl`, `wasm32-wasi`) |
| `--sysroot <path>` | Override target sysroot path (overrides `$TINOC_SYSROOT_DIR`) |
| `--profile <name>` | Select a named build profile from `tinoc.tncc` (`debug`, `release`, `fast`, `small`, or custom) |
| `--features <a,b>` | Enable comma-separated compile-time feature flags |
| `--no-default-features` / `--all-features` | Disable default features or enable all declared features |
| `--no-build-script` | Skip running `build.tnc` before compilation |
| `--bin [<name>]` / `--example <name>` / `--lib` | Select a binary, example, or library target to build or run |
| `--static` / `--shared` / `--emit-header` | Build static/shared libraries and emit a C `.h` header |
| `-p, --package <name>` | Target a specific workspace member |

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
| `--only-fail` / `--include-std` | `test`: print only failing tests, or also run `std/` tests |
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
| `TINOC_CC` | Preferred C compiler override for `tinoc` |
| `TINOC_SYSROOT_DIR` | Override directory for installed cross-compilation sysroots |
| `TINOC_TCC_DIR` | Override directory for `libtcc` runtime/include files |
| `AR` / `PKG_CONFIG` / `PREFIX` / `XDG_DATA_HOME` | Archiver, `pkg-config` binary, install prefix, and XDG data root |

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
        cc: "",                   // optional C compiler override
        out_dir: "tinoc-out",
        std_path: "",             // optional custom std/ path
        script: "build.tnc",      // optional JIT build script
        links: [],                // e.g. ["m", "sqlite3"]
        c_flags: [],              // extra flags passed to the C backend
        c_sources: [],            // extra C source files to compile and link
        c_includes: [],           // extra C header search directories
        pkg_config: [],           // pkg-config package names
    },

    // Additional top-level sections: lib, bins, examples, test (dir), profiles, features, target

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

## `build.tnc` Environment Variables and `tinoc:*` Directives

When `build.tnc` runs (JIT via `libtcc`), Tinoc sets 7 environment variables: `TINOC_MANIFEST_DIR`, `TINOC_OUT_DIR`, `TINOC_PROFILE`, `TINOC_TARGET_OS`, `TINOC_TARGET_ARCH`, `TINOC_TARGET_TRIPLE`, and `TINOC_FEATURES`. The script prints any of the 9 directives below to `stdout`:

`tinoc:link-lib=<name>`, `tinoc:link-search=<dir>`, `tinoc:c-flag=<flag>`, `tinoc:c-include=<dir>`, `tinoc:c-source=<path>`, `tinoc:feature=<name>`, `tinoc:pkg-config=<pkg>`, `tinoc:warning=<msg>`, and `tinoc:error=<msg>`.

## `tinoc.lock` Lockfile

Whenever you add or update Git dependencies (`tinoc pkg add ... --git ...`, `tinoc pkg update`, `tinoc pkg sync`), Tinoc writes a deterministic **`tinoc.lock`** file next to `tinoc.tncc` pinning each dependency's exact Git commit hash, resolved source, and `sha256` integrity checksum. Commit `tinoc.lock` to version control for applications so every teammate and CI runner builds the exact same code.
{% endraw %}
