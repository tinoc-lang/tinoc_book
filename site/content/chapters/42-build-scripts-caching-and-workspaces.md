+++
title = "42. Build Scripts, Caching, and Workspaces"
description = "Run JIT build.tnc scripts, use v2 parallel module caching, configure profiles and features, and manage workspaces and vendored packages."
weight = 42

[extra]
part = 8
part_label = "Part VIII · Networking, Data Formats, Concurrency & Advanced Tooling"
short_label = "42. Build Scripts, Caching, and Workspaces"
+++
{% raw %}
# Chapter 42: Build Scripts, Caching, and Workspaces

As a Tinoc project grows beyond a few files, you often need custom C flags, conditional features, fast incremental rebuilds, and multi-package workspaces. Tinoc `beta-v1.0-p1` handles all of these inside `tinoc` itself, so you do not need Make or CMake on top.

## JIT Build Scripts (`build.tnc`)

If you put a `build.tnc` file at the root of your package (or set `build.script` in `tinoc.tncc`), `tinoc build`, `tinoc run`, and `tinoc test` compile and run it in memory via `libtcc` JIT before building your project. Pass `--no-build-script` if you want to skip it.

Tinoc passes seven environment variables to `build.tnc`:

- `TINOC_MANIFEST_DIR`: absolute path to the package root.
- `TINOC_OUT_DIR`: directory for generated files.
- `TINOC_PROFILE`: active build profile name (for example `"debug"`, `"release"`, or a custom profile).
- `TINOC_TARGET_OS`: target OS (`"linux"`, `"macos"`, `"windows"`, `"wasi"`).
- `TINOC_TARGET_ARCH`: target CPU architecture (`"x86_64"`, `"aarch64"`, `"riscv64"`, `"arm"`, `"wasm32"`).
- `TINOC_TARGET_TRIPLE`: full target triple string.
- `TINOC_FEATURES`: comma-separated list of enabled feature names.

Your `build.tnc` script communicates back to `tinoc` by printing `tinoc:*` directive lines to `stdout`. There are 9 supported directives:

| Directive | Effect |
| --- | --- |
| `tinoc:link-lib=<name>` | Links a native library (adds `-l<name>`). |
| `tinoc:link-search=<dir>` | Adds a library search path (`-L<dir>`, relative to manifest root). |
| `tinoc:c-flag=<flag>` | Passes a raw flag to the C compiler. |
| `tinoc:c-include=<dir>` | Adds a C header include path (`-I<dir>`). |
| `tinoc:c-source=<path>` | Compiles and links an extra C source file. |
| `tinoc:feature=<name>` | Turns on a compile-time feature flag for `@has_feature(name)`. |
| `tinoc:pkg-config=<pkg>` | Queries `pkg-config --cflags --libs <pkg>` automatically. |
| `tinoc:warning=<msg>` | Prints a `warning[BUILD.TNC]` message to `stderr`. |
| `tinoc:error=<msg>` | Stops the build immediately with a fatal error message. |

**Listing 42.1: A `build.tnc` script emitting `tinoc:*` directives (`code/ch42/01_build_script_demo.tnc`)**

```tinoc
import std {
    io;
    os;
}

// Example of a build.tnc script that prints tinoc:* directives to stdout.
// When placed at the project root as `build.tnc`, `tinoc build` runs it
// automatically before compiling your package.
proc main(): i32 {
    let profile = os.env("TINOC_PROFILE").unwrap_or("debug");
    let target_os = os.env("TINOC_TARGET_OS").unwrap_or(@target_os());
    let target_arch = os.env("TINOC_TARGET_ARCH").unwrap_or(@target_arch());

    io.printlnf("tinoc:c-flag=-DAPP_PROFILE=\"{}\"", profile);
    io.printlnf("tinoc:warning=configuring build for {}/{} ({})", target_os, target_arch, profile);

    if @build_profile() == "release" {
        io.println("tinoc:feature=fast_path");
    }
    return 0;
}
```

Exact terminal output when run directly:

```text
tinoc[RUN]: code/ch42/01_build_script_demo.tnc
  ╭─[ debug · builtin ]
  ├─ front   21.85 ms  lex · parse · sema · codegen
  ├─ cc       4.13 ms  <jit>
  ╰─ ok      25.98 ms
tinoc:c-flag=-DAPP_PROFILE="debug"
tinoc:warning=configuring build for linux/x86_64 (debug)
```

## Features and Build Profiles

You can declare optional feature flags and custom build profiles in `tinoc.tncc`:

```text
features: {
    default: ["metrics"],
    metrics: [],
    sqlite: ["metrics"],
}

profiles: {
    dev-fast: {
        opt: 1,
        debug: true,
    },
}
```

Then control them from the CLI:

- `--features a,b`: enable specific features (comma-separated).
- `--no-default-features`: turn off the `default` feature list.
- `--all-features`: turn on every feature declared in `tinoc.tncc`.
- `--profile <name>`: pick a named profile from `profiles` (or built-in `debug`, `release`, `fast`, `small`).

Inside your Tinoc code, check active features and profiles at compile time with `@has_feature("name")` and `@build_profile()`.

**Listing 42.2: Checking `@build_profile()` and `@has_feature(...)` (`code/ch42/02_features_and_profiles.tnc`)**

```tinoc
import std {
    io;
}

proc main(): i32 {
    io.printlnf("profile={}", @build_profile());
    io.printlnf("has_metrics={}", @has_feature("metrics"));
    io.printlnf("has_sqlite={}", @has_feature("sqlite"));

    if @has_feature("metrics") {
        io.println("metrics enabled at compile time");
    } else {
        io.println("metrics disabled (pass --features metrics to enable)");
    }
    return 0;
}
```

Exact terminal output with default flags:

```text
tinoc[RUN]: code/ch42/02_features_and_profiles.tnc
  ╭─[ debug · builtin ]
  ├─ front   21.22 ms  lex · parse · sema · codegen
  ├─ cc       3.97 ms  <jit>
  ╰─ ok      25.19 ms
profile=debug
has_metrics=false
has_sqlite=false
metrics disabled (pass --features metrics to enable)
```

And with `--features metrics`:

```text
tinoc[RUN]: code/ch42/02_features_and_profiles.tnc
  ╭─[ debug · builtin ]
  ├─ front   21.03 ms  lex · parse · sema · codegen
  ├─ cc       3.75 ms  <jit>
  ╰─ ok      24.78 ms
profile=debug
has_metrics=true
has_sqlite=false
metrics enabled at compile time
```

## V2 Modular Caching and Parallel Builds

Tinoc uses a v2 per-module object cache stored under `.tinoc/cache/v2`. Each module is hashed from its source, compiler version, profile, features, and target, so unchanged modules are skipped on rebuilds.

- `-j <N>` or `--jobs <N>`: run up to `N` C compilation jobs in parallel.
- `--timings`: print a per-phase timing breakdown (frontend, cache hits, C compile, link) so you can see where build time goes.

## Workspaces, Dependency Trees, and Offline Vendoring

A workspace lets you keep several related packages in one Git repository with a shared `tinoc.lock` file:

```text
workspace: {
    members: ["crates/core", "crates/cli"],
}
```

Work with workspace members and dependencies using these commands:

- `tinoc build -p cli` (or `--package cli`): build or test a single workspace member.
- `tinoc pkg tree`: print the resolved dependency tree for the current package or workspace.
- `tinoc pkg vendor`: copy all resolved dependencies into a local `vendor/` folder for offline or reproducible builds.
- `tinoc.lock`: stores a `sha256` checksum for every resolved dependency so `tinoc` detects tampered or mismatched files before compiling.

## Summary

- `build.tnc` runs automatically via `libtcc` JIT before compilation and configures the build with `tinoc:*` stdout directives.
- Use `TINOC_MANIFEST_DIR`, `TINOC_OUT_DIR`, `TINOC_PROFILE`, `TINOC_TARGET_*`, and `TINOC_FEATURES` inside `build.tnc`.
- Use `--features`, `--no-default-features`, `--all-features`, `--profile`, `@has_feature`, and `@build_profile` for conditional builds.
- Speed up larger projects with `.tinoc/cache/v2`, `-j`/`--jobs`, and `--timings`.
- Use `workspace.members`, `-p`/`--package`, `tinoc pkg tree`, `tinoc pkg vendor`, and SHA-256 `tinoc.lock` files for multi-package projects.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

1. Run `code/ch42/02_features_and_profiles.tnc` with `--features metrics,sqlite` and check both boolean lines in the output.
2. Run `code/ch42/02_features_and_profiles.tnc` with `--release` and check what `@build_profile()` prints.
3. Add a `tinoc:error=...` branch to `01_build_script_demo.tnc` when an unsupported OS is seen, and test it inside a small `tinoc new` project.
4. Run a build with `--timings -j 4` on a multi-file project and compare the cold build time against the cached second build.
5. Create a small two-member workspace (`lib` + `app`) and build only `app` using `tinoc build -p app`.

</div>
</aside>

[Previous: Chapter 41](/chapters/41-structured-logging/) | [Next: Chapter 43](/chapters/43-cross-compilation-and-sysroots/)
{% endraw %}
