+++
title = "43. Cross-Compilation and Sysroots"
description = "Install self-contained musl and WASI sysroots with tinoc target, write target-aware code, and cross-compile without Zig."
weight = 43

[extra]
part = 8
part_label = "Part VIII · Networking, Data Formats, Concurrency & Advanced Tooling"
short_label = "43. Cross-Compilation and Sysroots"
+++
{% raw %}
# Chapter 43: Cross-Compilation and Sysroots

Normally a compiler only builds binaries for the machine you are sitting at. If you develop on an x86_64 Linux laptop or an ARM64 Android Termux phone, you often want to build binaries for other platforms too—like a static Linux server binary or a WebAssembly WASI module.

Tinoc `beta-v1.0-p1` ships a built-in sysroot manager (`tinoc target`) that downloads clean, Zig-free musl and WASI sysroots on demand, so you can cross-compile with `clang` and `lld` straight from `tinoc build --target <triple>`.

## Managing Sysroots (`tinoc target`)

Use the `tinoc target` subcommand to inspect and manage installed sysroots:

- `tinoc target list`: show all 5 supported built-in targets and whether each sysroot is installed.
- `tinoc target add <triple>`: download and unpack the sysroot for `<triple>`.
- `tinoc target remove <triple>`: delete an installed sysroot to free disk space.
- `tinoc target dir`: print the sysroot storage directory (defaults to `$XDG_DATA_HOME/tinoc/sysroots` or `~/.local/share/tinoc/sysroots`, overridable via `TINOC_SYSROOT_DIR`).

The 5 built-in targets are:

| Target triple | Aliases accepted | Output type |
| --- | --- | --- |
| `wasm32-wasi` | `wasm32-wasip1` | WebAssembly WASI `.wasm` module |
| `aarch64-linux-musl` | `arm64-linux-musl` | Static 64-bit ARM Linux ELF |
| `x86_64-linux-musl` | `amd64-linux-musl` | Static 64-bit x86 Linux ELF |
| `riscv64-linux-musl` | — | Static 64-bit RISC-V Linux ELF |
| `arm-linux-musleabihf` | `armv7-linux-musleabihf`, `armv7a-linux-musleabihf` | Static 32-bit ARM hard-float Linux ELF |

Once a sysroot is installed, cross-compiling is a single flag:

```sh
tinoc target add aarch64-linux-musl
tinoc build --target aarch64-linux-musl --release -o out/app-arm64

tinoc target add wasm32-wasi
tinoc build --target wasm32-wasi -o out/app.wasm
```

If you maintain your own custom sysroot, pass `--sysroot <path>` on the CLI or set `TINOC_SYSROOT_DIR`.

## Per-Target Overrides in `tinoc.tncc`

When different targets need different C libraries, flags, or sysroots, put them under `target.<triple>` in `tinoc.tncc`:

```text
target: {
    "x86_64-linux-musl": {
        links: ["m"],
        c_flags: ["-static"],
    },
    "wasm32-wasi": {
        c_flags: ["-DNO_SOCKETS"],
    },
}
```

Each target block supports `sysroot`, `links`, `c_flags`, `c_sources`, `c_includes`, and `pkg_config`.

## Compile-Time Target Builtins

Tinoc gives you four `@` builtins that resolve to the **target** platform (not the host machine) during compilation:

- `@target_os()`: `"linux"`, `"macos"`, `"windows"`, `"wasi"`, or `"unknown"`.
- `@target_arch()`: `"x86_64"`, `"aarch64"`, `"riscv64"`, `"arm"`, `"wasm32"`, or `"unknown"`.
- `@target_pointer_width()`: `64` or `32`.
- `@target_endian()`: `"little"` or `"big"`.

**Listing 43.1: Inspecting target properties at compile time (`code/ch43/01_target_builtins.tnc`)**

```tinoc
import std {
    io;
}

proc main(): i32 {
    io.printlnf("target_os={}", @target_os());
    io.printlnf("target_arch={}", @target_arch());
    io.printlnf("pointer_width={}-bit", @target_pointer_width());
    io.printlnf("endian={}", @target_endian());

    if @target_os() == "wasi" {
        io.println("mode=WebAssembly WASI");
    } else if @target_os() == "linux" {
        io.println("mode=POSIX Linux");
    } else {
        io.println("mode=Other OS");
    }
    return 0;
}
```

Exact terminal output on x86_64 Linux:

```text
tinoc[RUN]: code/ch43/01_target_builtins.tnc
  ╭─[ debug · builtin ]
  ├─ front   19.85 ms  lex · parse · sema · codegen
  ├─ cc       3.61 ms  <jit>
  ╰─ ok      23.47 ms
target_os=linux
target_arch=x86_64
pointer_width=64-bit
endian=little
mode=POSIX Linux
```

## Portable System Headers (`__has_include`)

Some platforms (like `wasm32-wasi`) do not provide every POSIX header such as `<sys/wait.h>` or `<netdb.h>`. When Tinoc emits C code for `extern <header.h>` blocks, it wraps system `#include <...>` lines in `#if defined(__has_include)` guards automatically. That way, importing `std` modules that declare optional POSIX bindings does not break compilation on WASI if your program never calls those missing functions.

**Listing 43.2: Using system `extern <math.h>` portably (`code/ch43/02_portable_headers.tnc`)**

```tinoc
import std {
    io;
}

// System headers in `extern <...>` are automatically wrapped in
// `#if defined(__has_include)` guards in the generated C output so
// cross-compilation to targets like wasm32-wasi stays portable.
extern <math.h> {
    proc sqrt(x: f64): f64;
}

proc main(): i32 {
    let val: f64 = sqrt(81.0);
    io.printlnf("sqrt(81.0)={} on {}/{}", val, @target_os(), @target_arch());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch43/02_portable_headers.tnc
  ╭─[ debug · builtin ]
  ├─ front   15.96 ms  lex · parse · sema · codegen
  ├─ cc       5.96 ms  <jit>
  ╰─ ok      21.92 ms
sqrt(81.0)=9 on linux/x86_64
```

## Summary

- `tinoc target list|add|remove|dir` manages 5 built-in Zig-free sysroots (`wasm32-wasi`, `aarch64-linux-musl`, `x86_64-linux-musl`, `riscv64-linux-musl`, `arm-linux-musleabihf`).
- Cross-compile with `tinoc build --target <triple>` and customize per-target settings under `target.<triple>` in `tinoc.tncc`.
- Use `@target_os()`, `@target_arch()`, `@target_pointer_width()`, and `@target_endian()` to branch on the target platform.
- Tinoc automatically wraps `extern <...>` system headers in `__has_include` guards so cross-compiling to minimal targets like `wasm32-wasi` stays clean.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

1. Run `tinoc target list` and `tinoc target dir` on your machine to see which sysroots are installed and where they live.
2. Run `tinoc emit code/ch43/02_portable_headers.tnc -o /tmp/portable.c` and inspect the `__has_include(<math.h>)` guard in the generated C file.
3. Add a branch to `01_target_builtins.tnc` that prints `"32-bit target"` when `@target_pointer_width() == 32` and `"64-bit target"` otherwise.
4. Install `wasm32-wasi` with `tinoc target add wasm32-wasi` and compile `code/ch43/01_target_builtins.tnc` with `--target wasm32-wasi`.
5. Add a `target."aarch64-linux-musl"` override in a sample `tinoc.tncc` that adds `-static` to `c_flags`.

</div>
</aside>

[Previous: Chapter 42](/chapters/42-build-scripts-caching-and-workspaces/) | [Next: Appendix A](/chapters/appendix-a-language-reference/)
{% endraw %}
