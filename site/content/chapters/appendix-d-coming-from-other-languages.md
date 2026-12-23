+++
title = "Appendix D: Coming from C, C++, Go, or Rust"
description = "Side-by-side syntax translation table and the top 10 gotchas when switching to Tinoc from C, C++, Go, or Rust."
weight = 104

[extra]
part = 9
part_label = "Appendices · Complete Tinoc Reference"
short_label = "Appendix D: Coming from C, C++, Go, or Rust"
+++
{% raw %}
# Appendix D: Coming from C, C++, Go, or Rust

Already comfortable in C, C++, Go, or Rust? This cheat sheet maps familiar concepts straight to normal Tinoc **`beta-v1.0-p1`** and flags the biggest mental-model differences up front.

## Side-by-Side Syntax Translation

| Concept | C / C++ | Go | Rust | Tinoc |
| :--- | :--- | :--- | :--- | :--- |
| Immutable binding | `const int x = 5;` | `const x = 5` | `let x: i32 = 5;` | `let x: i32 = 5;` |
| Mutable binding | `int x = 5;` | `x := 5` | `let mut x: i32 = 5;` | `mut x: i32 = 5;` |
| Function / Proc | `int add(int a, int b)` | `func add(a, b int) int` | `fn add(a: i32, b: i32) -> i32` | `proc add(a: i32, b: i32): i32` |
| Non-null ref | `T&` (C++) | `*T` (nullable) | `&T` / `&mut T` | `&T` / `&mut T` (deref: `r.&`) |
| Nullable raw ptr | `T*` / `const T*` | `*T` | `*const T` / `*mut T` | `*T` / `*mut T` (deref: `p.*`) |
| Null literal | `NULL` / `nullptr` | `nil` | `ptr::null()` | `nullptr` |
| Slice | `std::span<T>` | `[]T` | `&[T]` / `&mut [T]` | `[]T` / `[]mut T` |
| String view | `std::string_view` | `string` | `&str` | `str` (`{ ptr, len }`) |
| Owned string | `std::string` | `strings.Builder` | `String` | `std.collections.String` |
| Logical AND / OR | `&&` / `\|\|` | `&&` / `\|\|` | `&&` / `\|\|` | `and` / `or` |
| Fallible return | errno / exceptions | `(T, error)` | `Result<T, E>` | `Err!T` + `try` / `catch` |
| Scope cleanup | RAII destructors | `defer` (func-scoped) | `Drop` trait | `defer` / `errdefer` (block-scoped, LIFO) |
| Generics | `template<typename T>` | `func f[T any](x T)` | `fn f<T>(x: T)` | `proc f(x: $T)` / `struct Box($T)` |
| Explicit cast | `static_cast<T>(x)` | `T(x)` | `x as T` | `@cast(T, x)` / `@bit_cast(T, x)` |
| Unit test | external framework | `func TestX(*testing.T)` | `#[test] fn x()` | `#test "name" proc x(): void` |
| Build script | `CMakeLists.txt` / `Makefile` | `go generate` | `build.rs` | `build.tnc` (JIT via `libtcc`, `tinoc:*` directives) |
| Cross-target sysroots | external cross-toolchain | `GOOS`/`GOARCH` | `rustup target add` | `tinoc target add <triple>` (5 built-in musl/WASI sysroots) |
| Target & feature checks | `#ifdef` macros | build tags | `cfg!(...)` | `@target_os()`, `@target_arch()`, `@has_feature(...)`, `@build_profile()` |
| Lockfile | N/A | `go.sum` | `Cargo.lock` | `tinoc.lock` (pinned commit + `sha256` checksum) |
| Networking, JSON, crypto, sync, log | external C libs | `net/http`, `encoding/json`, `crypto`, `sync`, `log` | crates (`reqwest`, `serde`, `ring`, `log`) | built-in `std.net`, `std.http`, `std.json`, `std.crypto`, `std.encoding`, `std.sync`, `std.log` |

## Top 10 Gotchas to Watch Out For

1. **Logical operators are words (`and`, `or`), not `&&` / `||`:** Bitwise operators are still `&`, `|`, `^`, `~`, `<<`, `>>`, while boolean logic uses `and`, `or`, and `!`.
2. **Two different postfix dereference operators:** Use **`r.&`** for non-null references (`&T`, `&mut T`) and **`p.*`** for nullable raw pointers (`*T`, `*mut T`). There is no `->` operator — postfix deref chains naturally (`p.*.field`).
3. **`if` and `switch` are statements, not expressions:** Write `mut x = a; if cond { x = b; }` instead of `let x = if cond { a } else { b };`.
4. **No angle brackets for generics:** Generic parameters always start with `$` (`$T`, `$N: usize`), and generic types use parentheses: `Vec(i32)`, `HashMap(str, usize)`, `Option(f64)`.
5. **No hidden destructors or GC:** Every heap allocation or collection (`Vec`, `String`, `HashMap`, `Arena`, `File`) is cleaned up explicitly with **`defer x.deinit();`** (or `errdefer` on error paths).
6. **`defer` is block-scoped (like Zig), not function-scoped (like Go):** A `defer` inside a loop body runs at the end of *each iteration*, not when the enclosing procedure exits.
7. **`str` is NOT null-terminated (`c_str` is):** Tinoc's `str` is a `{ ptr, len }` UTF-8 slice. When calling C variadic functions like `snprintf(..., "%s", s)`, bind `let s: c_str = "text";` (or use `String.as_cstr()`) — never pass a raw Tinoc `str` into C `...` varargs!
8. **Everything is module-private by default:** Prefix declarations and struct fields with `pub` (public anywhere) or `pkg` (same package/folder) when other files need access.
9. **Associated Procedures & Receiver Procedures, not classes:** Tinoc has no inheritance, no virtual methods, and no hidden `this`. Plain `struct` types hold data; Associated Procedures (`Type.init()`) and Receiver Procedures (`(self: &mut Type) push(...)`) are explicit procedures attached to a type.
10. **Explicit allocators win tests:** Prefer `.init_in(alloc)` and passing `alloc: mem.Allocator` into your core data structures so unit tests can drop in `mem.TrackingAllocator` and catch leaks automatically.
{% endraw %}
