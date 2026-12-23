+++
title = "Appendix A: Complete Language Reference"
description = "All 28 reserved keywords, contextual keywords, primitive and C ABI types, literals, operator precedence, 39 @ builtins, and 6 # directives in Tinoc beta-v1.0-p1."
weight = 101

[extra]
part = 9
part_label = "Appendices · Complete Tinoc Reference"
short_label = "Appendix A: Complete Language Reference"
+++
{% raw %}
# Appendix A: Complete Language Reference

This appendix is a fast lookup guide for Tinoc **`beta-v1.0-p1`**, verified directly against the compiler's lexer (`src/lexer.c`) and parser (`src/parser.c`).

## Reserved Keywords (28)

These 28 words are reserved by the lexer and can never be used as variable, type, or procedure names:

| Category | Keywords |
| :--- | :--- |
| Declarations | `proc`, `let`, `mut`, `const`, `struct`, `enum`, `type`, `extern` |
| Control flow | `if`, `else`, `while`, `loop`, `for`, `switch`, `break`, `continue`, `return` |
| Cleanup & errors | `defer`, `errdefer`, `try`, `catch` |
| Generics & comptime | `when`, `where` |
| Boolean & logic | `true`, `false`, `and`, `or` |
| Null pointer | `nullptr` |

### Contextual Keywords

These words have special meaning in specific grammar positions (such as imports, visibility, unions, raw addresses, and error enums) while remaining valid identifiers elsewhere:

- `pub`, `pkg` — module and package visibility modifiers
- `import`, `as`, `self` — module import paths, aliases, and `import self`
- `union` — C-ABI untagged union declaration
- `error` — error enum marker (`enum MyErr : error { ... }`)
- `raw` — direct raw address operator (`&raw x`, `&raw mut x`)

## Primitive and C ABI Types

| Family | Types |
| :--- | :--- |
| Signed integers | `i8`, `i16`, `i32`, `i64`, `isize` |
| Unsigned integers | `u8`, `u16`, `u32`, `u64`, `usize` |
| Floating-point | `f32`, `f64` |
| Text & logical | `bool`, `char` (32-bit Unicode scalar), `str` (`{ ptr: [*]u8, len: usize }`), `void` |
| Compound & pointers | `[N]T`, `[]T`, `[]mut T`, `&T`, `&mut T`, `*T`, `*mut T`, `[*]T`, `[*]mut T`, `Err!T` |
| C ABI types | `c_char`, `c_short`, `c_ushort`, `c_int`, `c_uint`, `c_long`, `c_ulong`, `c_str`, `va_list` |

## Literals

- **Integers:** decimal (`42`, `1_000_000`), hex (`0xFF`), binary (`0b1010`), octal (`0o755`).
- **Floats:** `3.14`, `1.5e-3`.
- **Strings:** `"hello\n"`, raw/escaped bytes (`\x1b`, `\0`, `\\`, `\"`), compile-time concatenation with `++`.
- **Characters / bytes:** `'a'`, `'\n'`, `'|'`.
- **Inferred struct / zero init:** `.{ .x = 1, .y = 2 }` or `.{}` (zero-initialized).

## Operator Precedence (Highest to Lowest)

| Priority | Operators | Category |
| :--- | :--- | :--- |
| 1 | `.*`, `.&`, `.field`, `()`, `[]`, `[a..b]` | Postfix (deref, field, call, index, slice) |
| 2 | `try`, `&`, `&mut`, `&raw`, `&raw mut`, `+`, `-`, `!`, `~` | Unary prefix |
| 3 | `*`, `/`, `%` | Multiplicative |
| 4 | `+`, `-`, `++` | Additive & compile-time string join |
| 5 | `<<`, `>>` | Bit shifts |
| 6 | `&` | Bitwise AND |
| 7 | `^` | Bitwise XOR |
| 8 | `\|` | Bitwise OR |
| 9 | `<`, `<=`, `>`, `>=` | Relational |
| 10 | `==`, `!=` | Equality |
| 11 | `and` | Logical AND |
| 12 | `or` | Logical OR |
| 13 | `catch` | Error fallback |

Assignment (`=`, `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`) is a **statement**, not an expression.

## All 39 `@` Builtins

| Category | Builtin | Signature / Purpose |
| :--- | :--- | :--- |
| Casting & layout | `@cast(T, expr)` | Explicit checked/numeric/pointer conversion to `T` |
| | `@bit_cast(T, expr)` | Reinterpret raw bits as `T` (same byte size required) |
| | `@size_of(T)` | Byte size of type `T` (`usize`) |
| | `@align_of(T)` | Alignment of type `T` in bytes (`usize`) |
| Numeric helpers | `@min(a, b)` | Minimum of two numeric values |
| | `@max(a, b)` | Maximum of two numeric values |
| | `@clamp(v, lo, hi)` | Clamp `v` into `[lo, hi]` |
| | `@abs(v)` | Absolute value of a numeric value |
| Assertions & diagnostics | `@assert(cond)` | Abort with file/line info if `cond` is false |
| | `@assert_eq(a, b)` | Abort if `a != b` |
| | `@error_name(err)` | Return variant name (`str`) of an error enum value |
| | `@enum_name(val)` | Return variant name (`str`) of any enum value |
| | `@compile_error(msg)` | Halt compilation with custom error message (inside `when`) |
| Type predicates | `@is_int(T)` | True if `T` is any signed or unsigned integer type |
| | `@is_float(T)` | True if `T` is `f32` or `f64` |
| | `@is_signed(T)` | True if `T` is a signed integer type |
| | `@is_unsigned(T)` | True if `T` is an unsigned integer type |
| | `@is_bool(T)` | True if `T` is `bool` |
| | `@is_pointer(T)` | True if `T` is a raw or multi pointer (`*T`, `[*]T`) |
| | `@is_ref(T)` | True if `T` is a reference (`&T`, `&mut T`) |
| | `@is_slice(T)` | True if `T` is a slice (`[]T`, `[]mut T`) |
| | `@is_array(T)` | True if `T` is a fixed-size array (`[N]T`) |
| | `@is_struct(T)` | True if `T` is a `struct` |
| | `@is_union(T)` | True if `T` is a `union` |
| | `@is_enum(T)` | True if `T` is an `enum` |
| Reflection | `@has_field(T, "name")` | True if struct `T` has a field named `"name"` |
| | `@type_name(T)` | Human-readable name of type `T` (`str`) |
| | `@fields_of(T)` | Compile-time field list for `when for @fields_of(T) -> f` (`f.name`, `f.index`, `f.is_pub`) |
| | `@field(val, name)` | Access struct field by compile-time field name |
| C varargs | `@va_start(ap)` | Initialize C `va_list` |
| | `@va_arg(T, ap)` | Read next argument of type `T` from `va_list` |
| | `@va_end(ap)` | Clean up C `va_list` |
| | `@va_copy(dst, src)` | Copy C `va_list` state |
| Build & target | `@has_feature("name")` | `true` if feature `name` is active (`tinoc.tncc`, `--features`, or `build.tnc`) |
| | `@build_profile()` | Active build profile name (`str`, e.g. `"debug"`, `"release"`) |
| | `@target_os()` | Target OS (`"linux"`, `"macos"`, `"windows"`, `"wasi"`, `"unknown"`) |
| | `@target_arch()` | Target CPU arch (`"x86_64"`, `"aarch64"`, `"riscv64"`, `"arm"`, `"wasm32"`) |
| | `@target_pointer_width()` | Target pointer width in bits (`64` or `32`) |
| | `@target_endian()` | Target byte order (`"little"` or `"big"`) |

## All 6 `#` Directives / Tags

| Tag | Syntax | Purpose |
| :--- | :--- | :--- |
| `#link` | `#link "m"` | Pass `-l<name>` to the C linker for an `extern` or `extern import` block |
| `#cname` | `#cname "sqrt"` | Map a Tinoc declaration to a specific C symbol name |
| `#c_struct` | `#c_struct` | Emit C tagged `struct Name` / `union Name` (without `typedef`) to match C headers |
| `#align` | `#align 16` | Set explicit power-of-2 byte alignment on a `struct` |
| `#export` | `#export` / `#export "sym"` | Export a procedure or global with an unmangled C symbol name (not allowed on `main`) |
| `#test` | `#test` / `#test "name"` | Mark a `proc(): void` as a unit test discovered by `tinoc test` |
{% endraw %}
