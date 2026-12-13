+++
title = "Chapter 28: Files, OS, Time, Math, and Terminal"
description = "Work with files, environment variables, monotonic clocks, math utilities, and ANSI terminal output using Tinoc's standard library."
weight = 28

[extra]
part = 6
part_label = "Part VI · Projects, Stdlib, Tooling & C Interop"
short_label = "28. Files, OS, Time, Math, and Terminal"
+++
{% raw %}
# Chapter 28: Files, OS, Time, Math, and Terminal

In [Chapter 25](/chapters/25-standard-collections/), we worked with in-memory data structures (`Vec`, `String`, `HashMap`). Real programs also talk to the outside world: they read and write files, inspect environment variables, measure elapsed time, crunch floating-point math, and print clean terminal output.

Tinoc's standard library organizes these capabilities into five small, focused modules: `std.fs`, `std.os`, `std.time`, `std.math`, and `std.term`. Every fallible operation returns a typed error union (from [Chapter 19](/chapters/19-error-unions-try-and-catch/)) and pairs naturally with `defer` (from [Chapter 20](/chapters/20-cleanup-defer-and-errdefer/)) and `mem.Arena` (from [Chapter 24](/chapters/24-arenas-buffers-pools-tracking/)).

## Files and Operating System (`std.fs` and `std.os`)

`std.fs` gives you both one-shot convenience procedures and low-level `File` handles:

- **One-shot helpers**: `fs.write_file(path, text)`, `fs.append_file(path, text)`, `fs.read_file(&mut arena, path)`, `fs.read_bytes(&mut arena, path)`, `fs.copy_file(src, dst)`.
- **Metadata and paths**: `fs.exists(path)`, `fs.is_file(path)`, `fs.is_dir(path)`, `fs.file_size(path)`, `fs.remove(path)`, `fs.rename(old, new)`, `fs.mkdir(path)`, `fs.rmdir(path)`.
- **Streaming handle**: `fs.File.open_read(path)`, `fs.File.create(path)`, `fs.File.open_append(path)` with Receiver Procedures `.read(buf)`, `.write_str(s)`, `.flush()`, and `.close()`.

`std.os` covers process and environment interaction:

- **Environment**: `os.env(name)`, `os.env_or(name, fallback)`, `os.has_env(name)`, `os.set_env(name, val)`, `os.unset_env(name)`.
- **Process and directories**: `os.pid()`, `os.cwd(&mut arena)`, `os.chdir(path)`, `os.temp_dir()`, `os.exit(code)`, `os.args(argc, argv)`.
- **Subprocesses**: `os.run(cmd)` and `os.run_capture(cmd)` (returning a `CmdResult` with `.ok()` and `.deinit()`).

Notice how `fs.read_file(&mut arena, path)` takes an `&mut mem.Arena`! Instead of hiding a secret heap allocation that you might forget to free, `std.fs` allocates the file text inside your arena, and one `defer arena.destroy();` releases everything when the scope exits.

Let us run `code/ch28/01_files_and_os.tnc`:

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
Process PID : 8187
File exists : true (46 bytes)
User env    : Prathmesh
--- File contents ---
Prathmesh: compiler
Yash: stdlib
Avi: tooling
```

Look how clean the cleanup is: `defer { fs.remove(path) catch {}; }` guarantees the temporary file is deleted even if `fs.file_size` or `fs.read_file` returns an error halfway through.

## Time, Math, and Terminal (`std.time`, `std.math`, `std.term`)

When you need to measure how fast a loop runs, never subtract wall-clock timestamps (`unix_secs()`), because system clocks can jump backward during NTP sync. Use a **monotonic clock** instead:

- `time.Instant.now()` + `.elapsed()` returns a `time.Duration` (with `.as_ns()`, `.as_us()`, `.as_ms()`, `.as_secs()`, `.as_secs_f64()`).
- `time.Stopwatch.start_new()` adds `.pause()`, `.resume()`, `.reset()`, and `.elapsed()`.
- `time.sleep_ms(ms)` and `time.sleep_us(us)` pause execution cleanly.

`std.math` supplies the numeric essentials: `min`, `max`, `clamp`, `abs`, `sqrt`, `pow`, `sin`/`cos`/`tan`, `floor`/`ceil`/`round`/`trunc`, `log`/`exp`, `lerp`, `approx_eq`, `deg_to_rad`, and `rad_to_deg`.

`std.term` lets your CLI detect whether output is going to an interactive terminal or a piped file (`term.stdout_is_tty()`, `term.supports_color()`, `term.term_size()`) and emit ANSI color/style codes (`term.Color`, `term.BOLD`, `term.RESET`, `term.write_colored`) only when appropriate.

<aside class="callout callout-note">
<div class="callout-title">Note</div>
<div class="callout-body">

Already know C? Notice we did not even need `#link "m"` here — `std.math` handles linking automatically, and `std.time` hides platform `clock_gettime` details behind `Instant` and `Stopwatch`.

</div>
</aside>

Let us run `code/ch28/02_time_math_term.tnc`:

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
    io.printlnf("deg_to_rad(180) ~= pi   : {}", math.approx_eq(rad, 3.14159265, 0.0001));
    io.printlnf("stdout is TTY           : {} (color: {})", term.stdout_is_tty(), term.supports_color());
    return 0;
}
```

Exact terminal output (timing and TTY values depend on your machine and whether output is piped):

```text
tinoc[RUN]: code/ch28/02_time_math_term.tnc
  ╭─[ debug · builtin ]
  ├─ front   11.70 ms  lex · parse · sema · codegen
  ├─ cc       2.54 ms  <jit>
  ╰─ ok      14.24 ms
Benchmark by Prathmesh, Yash & Avi
Sum of sqrts (1..=1000) : 21097
Elapsed time            : 6 us (monotonic >= 0: true)
lerp(10, 50, 0.25)      : 20
clamp(140, 0, 100)      : 100
deg_to_rad(180) ~= pi   : true
stdout is TTY           : false (color: false)
```

## Common Compile-Time Mistake: Ignoring a Filesystem Error Union

Every I/O operation can fail (disk full, missing permission, bad path). Tinoc refuses to let you silently drop a `FsErr!void` return value. Look at `code/ch28/fail_01_unhandled_fs_err.tnc`:

```tinoc
import std.fs;

proc main(): i32 {
    // Error: fs.write_file returns FsErr!void; cannot discard error union
    fs.write_file("tinoc_unhandled.txt", "hello");
    return 0;
}
```

Exact compiler diagnostic:

```text
error[SEMA]: error union value must be handled
  ╭─[ code/ch28/fail_01_unhandled_fs_err.tnc:5:5 ]
  │
4 │     // Error: fs.write_file returns FsErr!void; cannot discard error union
5 │     fs.write_file("tinoc_unhandled.txt", "hello");
  │     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ error union value must be handled
6 │     return 0;
  │
  ├─ found:    FsErr!void
  ╰─ help:     handle with 'try', 'catch', or assign to a variable
```

Always handle filesystem results explicitly with `try` (inside an error-returning procedure) or `catch` (at the call site).

<aside class="callout callout-try-it">
<div class="callout-title">Try It Yourself</div>
<div class="callout-body">

### Exercises

### Warm-Up
1. Modify `01_files_and_os.tnc` to append a fourth line `"Team: Tinoc\n"` and check how the reported byte size changes.
2. Print `os.env_or("HOME", "(unknown)")` and `os.temp_dir()` using `io.printlnf`.
3. In `02_time_math_term.tnc`, compute `math.pow(2.0, 10.0)` and `math.log2(1024.0)` and print both with `io.printlnf`.
4. Check `term.supports_color()` in a small program: if `true`, print `"OK"` in green using `term.Color.Green.fg_code()` and `term.RESET`; otherwise print plain `"OK"`.

### Practice
5. Write a procedure `copy_and_verify(src: str, dst: str): fs.FsErr!bool` that copies `src` to `dst`, compares their sizes with `fs.file_size`, and cleans up `dst` using `defer`.
6. Use `time.Stopwatch` with `.pause()` and `.resume()` to measure only the math loop while skipping a `time.sleep_ms(10)` call in the middle.
7. Write a helper `distance_2d(x1: f64, y1: f64, x2: f64, y2: f64): f64` using `math.sqrt` and verify it against `(0, 0)` to `(3, 4)` using `math.approx_eq`.
8. Check whether `fs.is_dir(os.temp_dir())` returns `true`, and print a friendly message using `io.printlnf`.

### Build It
9. Build a tiny line counter: write a multi-line file to `/tmp/`, read it back with `fs.read_file(&mut arena, path)`, count how many `\n` bytes appear, and print lines and bytes.
10. Build a simple progress banner using `std.term`: read `term.term_size()` and print a header bar that adapts its width to `size.cols` (clamped between 20 and 80 via `math.clamp`).
11. Write a mini benchmark harness procedure that runs a loop 5 times, records the fastest and slowest `Duration` in microseconds, and prints a summary table with `io.printlnf`.

### Challenge
12. Create a safe file-backup helper: given a file path, copy it to `<path>.bak`, write new content, and use `errdefer` (from [Chapter 20](/chapters/20-cleanup-defer-and-errdefer/)) to restore or clean up if a later step fails.
13. Write a mini `env_report` CLI that inspects a slice of environment variable names (`["USER", "HOME", "SHELL", "TINOC_STD"]`), prints whether each is set (`os.has_env`) and its value or `"(unset)"`, and exits with code `0` if all are set or `1` otherwise.

</div>
</aside>
{% endraw %}
