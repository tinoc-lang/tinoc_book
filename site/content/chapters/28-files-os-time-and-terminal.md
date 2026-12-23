+++
title = "28. Files, OS, Time, Math, and Terminal"
description = "Work with files, streaming handles, OS subprocesses, monotonic clocks, checked math, and ANSI terminal output using Tinoc's standard library."
weight = 28

[extra]
part = 6
part_label = "Part VI · Projects, Stdlib, Tooling & C Interop"
short_label = "28. Files, OS, Time, Math, and Terminal"
+++
{% raw %}
# Chapter 28: Files, OS, Time, Math, and Terminal

In [Chapter 25](/chapters/25-standard-collections/), we worked with in-memory data structures (`Vec`, `String`, `HashMap`). Real programs also talk to the outside world: they read and write files, run subprocesses, inspect environment variables, measure elapsed time, perform checked math, and print clean terminal output.

Tinoc's standard library puts these tools into five modules: `std.fs`, `std.os`, `std.time`, `std.math`, and `std.term`. Every fallible operation returns a typed error union (from [Chapter 19](/chapters/19-error-unions-try-and-catch/)) and pairs naturally with `defer` (from [Chapter 20](/chapters/20-cleanup-defer-and-errdefer/)) and `mem.Arena` (from [Chapter 24](/chapters/24-arenas-buffers-pools-tracking/)).

## Files and Operating System (`std.fs` and `std.os`)

`std.fs` gives you both one-shot helpers and streaming `File` handles:

- **One-shot helpers**: `fs.write_file(path, text)`, `fs.write_bytes(path, data: []u8)`, `fs.append_file(path, text)`, `fs.read_file(&mut arena, path): FsErr!str`, `fs.read_to_string(path): FsErr!String` (heap `String`, no arena needed), `fs.read_bytes(path): FsErr!Vec(u8)`, `fs.copy_file(src, dst)`.
- **Metadata and paths**: `fs.exists(path)`, `fs.is_file(path)`, `fs.is_dir(path)`, `fs.file_size(path)`, `fs.remove(path)`, `fs.rename(old, new)`, `fs.mkdir(path)`, `fs.rmdir(path)`.
- **Streaming handle (`fs.File`)**: `File.open_read(path)`, `File.create(path)`, `File.open_append(path)` with Receiver Procedures `.read(buf)`, `.write(data: []u8)`, `.write_str(s)`, `.flush()`, `.size()`, `.is_open()`, `.close()` (returns `void`), and `.try_close(): FsErr!void`. For buffered line reading on file descriptors, see `io.read_line()` and `io.BufReader` in `std.io`.
- **Error variants (`fs.FsErr`)**: `OpenFailed`, `ReadFailed`, `WriteFailed`, `SeekFailed`, `RemoveFailed`, `RenameFailed`, `MkdirFailed`, `RmdirFailed`, `StatFailed`, `Closed`.

`std.os` covers process, environment, and subprocess interaction:

- **Environment**: `os.env(name): Option(str)`, `os.env_alloc(name): Option(String)`, `os.env_or(name, fallback)`, `os.has_env(name)`, `os.set_env(name, val)`, `os.unset_env(name)`.
- **Process and directories**: `os.pid()`, `os.cwd(): OsErr!String`, `os.chdir(path)`, `os.temp_dir()` (checks `$TMPDIR` first, falling back to `"/tmp"`, so it works on Linux, macOS, and Termux), `os.exit(code)`, `os.abort()`, `os.args(argc, argv)`.
- **Subprocesses**: `os.run(cmd): i32`, `os.run_capture(cmd): OsErr!CmdResult` (where `CmdResult` has `exit_code: i32`, `stdout: String`, `.ok()`, and `.deinit()`), `os.exec_argv(argv)`, and `os.spawn(argv)` for running commands without a shell.
- **Error variants (`os.OsErr`)**: `EnvFailed`, `GetCwdFailed`, `ChdirFailed`, `SpawnFailed`.

**Listing 28.1: Arena-backed file I/O with portable `os.temp_dir()` (`code/ch28/01_files_and_os.tnc`)**

```tinoc
import std {
    io;
    fs;
    os;
    mem;
    fmt;
}

proc run_file_demo(): fs.FsErr!void {
    mut arena: mem.Arena = mem.Arena.create(4096);
    defer arena.destroy();

    // Uses os.temp_dir() so it works on Linux, macOS, and Termux ($TMPDIR)
    mut path_buf = fmt.format("{}/tinoc_ch28_roster.txt", os.temp_dir());
    defer path_buf.deinit();
    let path: str = path_buf.as_str();

    try fs.write_file(path, "Prathmesh: compiler\nYash: stdlib\n");
    try fs.append_file(path, "Avi: tooling\n");
    defer {
        fs.remove(path) catch {};
    }

    let size: usize = try fs.file_size(path);
    let text: str = try fs.read_file(&mut arena, path);

    io.printlnf("Process PID : {}", os.pid());
    io.printlnf("File exists : {} ({} bytes)", fs.exists(path), size);
    io.printlnf("User env    : {}", os.env_or("TINOC_AUTHOR", "Prathmesh"));
    io.println("--- File contents ---");
    io.print(text);
}

proc main(): i32 {
    run_file_demo() catch -> e {
        io.printlnf("Filesystem error: {}", @error_name(e));
        return 1;
    };
    return 0;
}
```

Exact terminal output (your PID number will vary on each run):

```text
tinoc[RUN]: code/ch28/01_files_and_os.tnc
  ╭─[ debug · builtin ]
  ├─ front   14.65 ms  lex · parse · sema · codegen
  ├─ cc       2.60 ms  <jit>
  ╰─ ok      17.25 ms
Process PID : 8829
File exists : true (46 bytes)
User env    : Prathmesh
--- File contents ---
Prathmesh: compiler
Yash: stdlib
Avi: tooling
```

Now let's use streaming `fs.File`, `fs.read_to_string`, `fs.read_bytes`, `os.cwd()`, and `os.run_capture`:

**Listing 28.2: Streaming `fs.File`, `read_bytes`, `os.cwd`, and `os.run_capture` (`code/ch28/03_streaming_file_and_subproc.tnc`)**

```tinoc
import std {
    io;
    fs;
    os;
    fmt;
}

proc run_stream_demo(): fs.FsErr!void {
    mut path_buf = fmt.format("{}/tinoc_ch28_stream.txt", os.temp_dir());
    defer path_buf.deinit();
    let path: str = path_buf.as_str();

    // 1. Streaming write with fs.File
    mut out_f: fs.File = try fs.File.create(path);
    try out_f.write_str("Lead: Prathmesh\n");
    try out_f.write_str("Team: Yash, Avi\n");
    try out_f.flush();
    out_f.close();
    defer {
        fs.remove(path) catch {};
    }

    // 2. Read back as heap String (no Arena needed) and as Vec(u8) bytes
    mut whole = try fs.read_to_string(path);
    defer whole.deinit();
    mut raw = try fs.read_bytes(path);
    defer raw.deinit();

    io.printlnf("read_to_string len : {} bytes", whole.len());
    io.printlnf("read_bytes len     : {} bytes", raw.len());
}

proc main(): i32 {
    run_stream_demo() catch -> e {
        io.printlnf("File error: {}", @error_name(e));
        return 1;
    };

    // 3. Subprocess capture and working directory
    mut cwd = os.cwd() catch -> e {
        io.printlnf("cwd error: {}", @error_name(e));
        return 1;
    };
    defer cwd.deinit();
    io.printlnf("CWD length         : {} bytes", cwd.len());

    mut cmd = os.run_capture("echo hello-from-tinoc") catch -> e {
        io.printlnf("run_capture error: {}", @error_name(e));
        return 1;
    };
    defer cmd.deinit();
    io.printlnf("Subprocess ok={} -> {}", cmd.ok(), cmd.stdout.as_str());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch28/03_streaming_file_and_subproc.tnc
  ╭─[ debug · builtin ]
  ├─ front   19.39 ms  lex · parse · sema · codegen
  ├─ cc       2.80 ms  <jit>
  ╰─ ok      22.19 ms
read_to_string len : 32 bytes
read_bytes len     : 32 bytes
CWD length         : 42 bytes
Subprocess ok=true -> hello-from-tinoc
```

## Time, Math, and Terminal (`std.time`, `std.math`, `std.term`)

When measuring elapsed time, never subtract wall-clock timestamps (`unix_secs`, `unix_ms`, `unix_ns`), because system clocks can jump backward during NTP sync. Use a **monotonic clock** instead:

- `time.Instant.now()` + `.elapsed()` or `.duration_since(earlier)` returns a `time.Duration`.
- `time.Duration` constructors (`zero`, `from_ns`, `from_us`, `from_ms`, `from_secs`), converters (`.as_ns`, `.as_us`, `.as_ms`, `.as_secs`, `.as_secs_f64`), and math (`.add`, `.sub`, `.mul`, `.eq`, `.lt`, `.is_zero`), plus constants `NS_PER_US`, `NS_PER_MS`, `NS_PER_SEC`.
- `time.Stopwatch.start_new()` / `stopped()` with `.pause()`, `.resume()`, `.reset()`, `.is_running()`, and `.elapsed()`.
- `time.sleep(d)`, `time.sleep_ms(ms)`, and `time.sleep_us(us)`.

`std.math` supplies three groups of utilities:

- **Constants & floating-point math**: `PI`, `TAU`, `E`, `SQRT2`, `I8_MIN..U64_MAX`, `min`, `max`, `clamp`, `abs`, `sqrt`, `pow`, `sin`/`cos`/`tan`/`asin`/`acos`/`atan`/`atan2`, `floor`/`ceil`/`round`/`trunc`, `fabs`, `fmod`, `log`/`log2`/`log10`/`exp`, `lerp`, `approx_eq`, `deg_to_rad`, `rad_to_deg`, and float predicates `is_nan`, `is_inf`, `is_finite`.
- **Checked integer arithmetic**: `MathErr` (`Overflow`, `Underflow`, `DivisionByZero`) with `add_checked_i64`/`u64`, `sub_checked_i64`/`u64`, `mul_checked_i64`/`u64`, `div_checked_i64`/`u64`.
- **Integer & bit helpers**: `gcd`, `lcm`, `is_pow2`, `next_pow2`, `popcount_u64`, `clz_u64`, `ctz_u64`, `rotl_u64`, `rotr_u64`.

`std.term` detects TTYs (`is_tty(fd)`, `stdin_is_tty`, `stdout_is_tty`, `stderr_is_tty`, `supports_color`), queries window size (`term_size()` returning `TermSize { cols, rows }`), and writes ANSI styles (`Color.fg_code()`, `Color.bg_code()`, `BOLD`, `DIM`, `ITALIC`, `UNDERLINE`, `RESET`, `CLEAR_SCREEN`, `CLEAR_LINE`, `write_colored`, `write_styled`).

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

Already know C? Notice we did not need `#link "m"` here — `std.math` links `libm` automatically when needed, and `std.time` hides platform `clock_gettime` details behind `Instant` and `Stopwatch`.

</div>
</aside>

**Listing 28.3: Monotonic timing, floating-point math, and TTY checks (`code/ch28/02_time_math_term.tnc`)**

```tinoc
import std {
    io;
    time;
    math;
    term;
}

proc main(): i32 {
    let sw: time.Stopwatch = time.Stopwatch.start_new();

    // Small math workload
    mut acc: f64 = 0.0;
    for 1..=1000 -> i {
        acc += math.sqrt(@cast(f64, i));
    }

    let elapsed: time.Duration = sw.elapsed();
    let blended: f64 = math.lerp(10.0, 50.0, 0.25);
    let clamped: i32 = math.clamp(140, 0, 100);
    let rad: f64 = math.deg_to_rad(180.0);

    io.printlnf("Benchmark by Prathmesh, Yash & Avi");
    io.printlnf("Sum of sqrts (1..=1000) : {}", math.round(acc));
    io.printlnf("Elapsed time            : {} us (monotonic >= 0: {})", elapsed.as_us(), elapsed.as_ns() >= 0);
    io.printlnf("lerp(10, 50, 0.25)      : {}", blended);
    io.printlnf("clamp(140, 0, 100)      : {}", clamped);
    io.printlnf("deg_to_rad(180) ~= PI   : {}", math.approx_eq(rad, math.PI, 0.0001));
    io.printlnf("stdout is TTY           : {} (color: {})", term.stdout_is_tty(), term.supports_color());
    return 0;
}
```

Exact terminal output (timing and TTY values depend on your machine and whether output is piped):

```text
tinoc[RUN]: code/ch28/02_time_math_term.tnc
  ╭─[ debug · builtin ]
  ├─ front   16.08 ms  lex · parse · sema · codegen
  ├─ cc       2.54 ms  <jit>
  ╰─ ok      18.62 ms
Benchmark by Prathmesh, Yash & Avi
Sum of sqrts (1..=1000) : 21097
Elapsed time            : 37 us (monotonic >= 0: true)
lerp(10, 50, 0.25)      : 20
clamp(140, 0, 100)      : 100
deg_to_rad(180) ~= PI   : true
stdout is TTY           : false (color: false)
```

**Listing 28.4: Checked integer math, bit utilities, `Duration`, and `term_size` (`code/ch28/04_checked_math_and_term.tnc`)**

```tinoc
import std {
    io;
    math;
    time;
    term;
}

proc safe_divide(a: i64, b: i64): i64 {
    return math.div_checked_i64(a, b) catch -> e {
        io.printlnf("Caught math error: {}", @error_name(e));
        return -1;
    };
}

proc main(): i32 {
    // 1. Checked arithmetic catches overflow and division by zero cleanly
    let safe_sum: i64 = math.add_checked_i64(100, 250) catch 0;
    let div_res: i64 = safe_divide(42, 0);

    // 2. Integer/bit helpers and Duration arithmetic
    let g: u64 = math.gcd(48, 18);
    let p2: u64 = math.next_pow2(37);
    let bits: u32 = math.popcount_u64(0b1011_0101);
    let d1: time.Duration = time.Duration.from_ms(250);
    let d2: time.Duration = d1.mul(3);
    let sz: term.TermSize = term.term_size();

    io.printlnf("safe_sum={} div_fallback={} gcd(48,18)={} next_pow2(37)={} popcount={}", safe_sum, div_res, g, p2, bits);
    io.printlnf("250ms * 3 = {} ms | term cols={} rows={}", d2.as_ms(), sz.cols, sz.rows);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch28/04_checked_math_and_term.tnc
  ╭─[ debug · builtin ]
  ├─ front   18.45 ms  lex · parse · sema · codegen
  ├─ cc       2.61 ms  <jit>
  ╰─ ok      21.06 ms
Caught math error: DivisionByZero
safe_sum=350 div_fallback=-1 gcd(48,18)=6 next_pow2(37)=64 popcount=5
250ms * 3 = 750 ms | term cols=80 rows=24
```

## Common Compile-Time Mistake: Ignoring a Filesystem Error Union

**Listing 28.5: Discarding a `FsErr!void` error union (`code/ch28/fail_01_unhandled_fs_err.tnc`)**

```tinoc
import std.fs;

proc main(): i32 {
    // Error: fs.write_file returns FsErr!void; cannot discard error union
    fs.write_file("tinoc_unhandled.txt", "hello");
    return 0;
}
```

Compiler error:

```text
error[SEMA]: error union value must be handled
  ╭─[ code/ch28/fail_01_unhandled_fs_err.tnc:5:5 ]
  │
4 │     // Error: fs.write_file returns FsErr!void; cannot discard error union
5 │     fs.write_file("tinoc_unhandled.txt", "hello");
  │     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ error union value must be handled
6 │     return 0;
  │
  ├─ found:    FsErr!void
  ╰─ help:     handle with 'try', 'catch', or assign to a variable
```

Always handle filesystem results explicitly with `try` or `catch`.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Modify `01_files_and_os.tnc` to append a fourth line `"Team: Tinoc\n"` and check how the reported byte size changes.
2. Print `os.env_or("HOME", "(unknown)")` and `os.temp_dir()` using `io.printlnf`.
3. In `02_time_math_term.tnc`, compute `math.pow(2.0, 10.0)` and `math.log2(1024.0)` and print both with `io.printlnf`.
4. Check `term.supports_color()` in a small program: if `true`, print `"OK"` in green using `term.Color.Green.fg_code()` and `term.RESET`; otherwise print plain `"OK"`.

**Practice**

5. Write a procedure `copy_and_verify(src: str, dst: str): fs.FsErr!bool` that copies `src` to `dst`, compares their sizes with `fs.file_size`, and cleans up `dst` using `defer`.
6. Use `time.Stopwatch` with `.pause()` and `.resume()` to measure only the math loop while skipping a `time.sleep_ms(10)` call in the middle.
7. Write a helper `distance_2d(x1: f64, y1: f64, x2: f64, y2: f64): f64` using `math.sqrt` and verify it against `(0, 0)` to `(3, 4)` using `math.approx_eq`.
8. Trigger `MathErr.Overflow` using `math.add_checked_i64(math.I64_MAX, 1)` and print `@error_name(e)` in a `catch -> e` block.

**Build It**

9. Build a tiny line counter: write a multi-line file in `os.temp_dir()`, read it back with `fs.read_to_string`, count how many `\n` bytes appear, and print lines and bytes.
10. Build a simple progress banner using `std.term`: read `term.term_size()` and print a header bar that adapts its width to `size.cols` (clamped between 20 and 80 via `math.clamp`).
11. Write a mini benchmark helper procedure that runs a loop 5 times, records the fastest and slowest `Duration` in microseconds, and prints a summary with `io.printlnf`.

**Challenge**

12. Create a safe file-backup helper: given a file path, copy it to `<path>.bak`, write new content, and use `errdefer` (from [Chapter 20](/chapters/20-cleanup-defer-and-errdefer/)) to clean up if a later step fails.
13. Write a mini `env_report` CLI that inspects a slice of environment variable names (`["USER", "HOME", "SHELL", "TINOC_STD"]`), prints whether each is set (`os.has_env`) and its value or `"(unset)"`, and exits with code `0` if all are set or `1` otherwise.

</div>
</aside>
{% endraw %}
