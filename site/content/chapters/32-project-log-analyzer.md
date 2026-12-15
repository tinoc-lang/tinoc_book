+++
title = "32. Mini-Project 2: Fast Text and Log Analyzer"
description = "Build a zero-copy log scanner using Arena, str slices, HashMap, Stopwatch, and TTY-aware std.term formatting."
weight = 32

[extra]
part = 7
part_label = "Part VII · Real Projects & Roadmap"
short_label = "32. Mini-Project 2: Fast Text and Log Analyzer"
+++
{% raw %}
# Chapter 32: Mini-Project 2: Fast Text and Log Analyzer

Log files can grow to hundreds of megabytes. If a naive script allocates a new heap `String` for every line and every column, it wastes most of its CPU time inside `malloc` and `free`.

In Tinoc, you can scan logs with **zero per-line heap allocations**:
1. Load the entire log file once into a single `mem.Arena` using `fs.read_file(&mut arena, log_path)`.
2. Iterate lines with `string.lines(content)` and split columns with `string.split_byte(line, '|')` — every token is just a 16-byte `str` view pointing directly into the arena buffer!
3. Count per-user requests in a `HashMap(str, usize)` whose keys borrow directly from the arena with zero string copies.
4. Detect whether stdout is a real terminal (`term.is_tty(io.STDOUT_FD)`) so ANSI colors appear on screen but never pollute piped output or redirected files.

## Building the Zero-Copy Scanner

Notice how `analyze_log` does not allocate a single string while scanning `LEVEL|USER|ENDPOINT|LATENCY_MS` rows. Because `content` lives inside `arena` for the entire lifetime of `main`, every `user: str` key stored inside `by_user` stays valid until `arena.destroy()` runs at the end of `main`.

**Listing 32.1: Fast Arena-backed log analyzer (`code/ch32/01_log_analyzer.tnc`)**

```tinoc
import std {
    io;
    fs;
    os;
    mem;
    path;
    time;
    term;
    string;
}
import std.collections : HashMap;

struct LogStats {
    total_lines: usize;
    info_count: usize;
    warn_count: usize;
    error_count: usize;
    total_latency_ms: u64;
    max_latency_ms: u64;
}

proc analyze_log(text: str, by_user: &mut HashMap(str, usize)): LogStats {
    mut stats: LogStats = .{};
    mut lines = string.lines(text);

    loop {
        let opt = lines.next();
        if opt.is_none() {
            break;
        }
        let line: str = string.trim(opt.unwrap());
        if line.len == 0 {
            continue;
        }
        stats.total_lines += 1;

        // Format: LEVEL|USER|ENDPOINT|LATENCY_MS
        mut fields = string.split_byte(line, '|');
        let f_level = fields.next();
        let f_user = fields.next();
        let f_ep = fields.next();
        let f_ms = fields.next();
        if f_level.is_none() or f_user.is_none() or f_ep.is_none() or f_ms.is_none() {
            continue;
        }

        let level: str = f_level.unwrap();
        let user: str = f_user.unwrap();
        let ms: u64 = string.parse_u64(f_ms.unwrap()) catch 0;

        if string.eq(level, "INFO") {
            stats.info_count += 1;
        } else if string.eq(level, "WARN") {
            stats.warn_count += 1;
        } else if string.eq(level, "ERROR") {
            stats.error_count += 1;
        }

        stats.total_latency_ms += ms;
        if ms > stats.max_latency_ms {
            stats.max_latency_ms = ms;
        }

        let prev: usize = by_user.&.get_or(user, 0);
        by_user.&.put(user, prev + 1);
    }
    return stats;
}

proc main(): i32 {
    mut arena = mem.Arena.create(mem.kb(64));
    defer arena.destroy();

    let log_path: str = path.join(&mut arena, os.temp_dir(), "tinoc_ch32_access.log");
    let sample_log: str =
        "INFO|Prathmesh|/api/books|12\n" ++
        "INFO|Yash|/api/search|18\n" ++
        "WARN|Avi|/api/upload|145\n" ++
        "ERROR|Yash|/api/checkout|320\n" ++
        "INFO|Prathmesh|/api/docs|9\n" ++
        "WARN|Prathmesh|/api/search|95\n" ++
        "INFO|Avi|/api/books|11\n" ++
        "ERROR|Avi|/api/upload|410\n";

    fs.write_file(log_path, sample_log) catch -> e {
        io.eprintlnf("Write failed: {}", @error_name(e));
        return 1;
    };
    defer {
        fs.remove(log_path) catch {};
    }

    let sw = time.Stopwatch.start_new();
    let content: str = fs.read_file(&mut arena, log_path) catch -> e {
        io.eprintlnf("Read failed: {}", @error_name(e));
        return 1;
    };

    mut by_user = HashMap(str, usize).init();
    defer by_user.deinit();

    let stats: LogStats = analyze_log(content, &mut by_user);
    let elapsed_us: i64 = sw.elapsed().as_us();
    mut avg_ms: u64 = 0;
    if stats.total_lines > 0 {
        avg_ms = stats.total_latency_ms / @cast(u64, stats.total_lines);
    }

    let use_color: bool = term.is_tty(io.STDOUT_FD);
    mut c_head: str = "";
    mut c_err: str = "";
    mut c_rst: str = "";
    if use_color {
        c_head = term.BOLD;
        c_err = term.RED;
        c_rst = term.RESET;
    }

    io.printlnf("{}=== Tinoc Log Analyzer Report ==={}", c_head, c_rst);
    io.printlnf("Lines scanned: {} (INFO={}, WARN={}, {}ERROR={}{})",
        stats.total_lines, stats.info_count, stats.warn_count, c_err, stats.error_count, c_rst);
    io.printlnf("Latency (ms):  avg={} | max={}", avg_ms, stats.max_latency_ms);
    io.printlnf("Requests by user: Prathmesh={}, Yash={}, Avi={}",
        by_user.get_or("Prathmesh", 0),
        by_user.get_or("Yash", 0),
        by_user.get_or("Avi", 0));
    io.printlnf("Arena used: {} bytes (timed_ok={})", arena.used(), elapsed_us >= 0);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch32/01_log_analyzer.tnc
  ╭─[ debug · gcc ]
  ├─ front   91.21 ms  lex · parse · sema · codegen
  ├─ cc     194.56 ms  .tinoc/bin/01_log_analyzer
  ╰─ ok     285.77 ms
=== Tinoc Log Analyzer Report ===
Lines scanned: 8 (INFO=4, WARN=2, ERROR=2)
Latency (ms):  avg=127 | max=410
Requests by user: Prathmesh=3, Yash=2, Avi=3
Arena used: 242 bytes (timed_ok=true)
```

## Why This Pattern Scales

Look at the last line of output: **242 bytes** used in the entire arena for both the file path and the full log content! Because `defer` runs in LIFO order, `by_user.deinit()` runs *before* `arena.destroy()`, so the `HashMap` never holds dangling `str` slices.

<aside class="callout callout-watch-out">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"/><path d="M12 9v4"/><path d="M12 17h.01"/></svg><span>Watch Out</span></div>
<div class="callout-body">

Never call `arena.reset()` or `arena.destroy()` while a `HashMap(str, ...)` or `Vec(str)` still holds `str` slices pointing into that arena. Keep the arena alive longer than every structure that borrows slices from it.

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Add a second `HashMap(str, usize)` named `by_endpoint` to count requests per endpoint (`/api/books`, `/api/search`, `/api/upload`, etc.).
2. Track `min_latency_ms` inside `LogStats` and print `min`, `avg`, and `max`.
3. Add a `malformed_lines: usize` counter to `LogStats` and increment it whenever a non-empty line has fewer than 4 pipe-separated fields.
4. Print every entry in `by_user` using `mut it = by_user.iter();` and `it.next()` (remember `MapEntry` has `.key` and `.val`).

**Practice**

5. Accept a real log file path from CLI arguments (`os.args`) and fall back to the built-in sample log only when no file argument is passed.
6. Add a `--level ERROR` filter flag that prints only lines matching the requested log level.
7. Highlight `WARN` counts in `term.YELLOW` and `INFO` counts in `term.GREEN` whenever `term.is_tty(io.STDOUT_FD)` is `true`.
8. Measure how fast `analyze_log` scans 10,000 generated log lines by building a large log in a `String` and timing it with `time.Stopwatch` under `tinoc run --release`.

**Build It**

9. Track **total latency per endpoint** in a `HashMap(str, u64)` and print the slowest average endpoint.
10. Collect all latencies into a `Vec(u64)`, sort them with `slice.sort(latencies.as_mut_slice())`, and print the **p50 (median)** and **p95** latency!
11. Print a simple ASCII bar chart of request counts per user using `String.push_repeat("#", count)`.

**Challenge**

12. Replace `fs.read_file` with streaming `fs.File.open_read` + a 4 KB stack buffer so your analyzer can scan gigabyte-sized logs using constant RAM!
13. Export the report as a valid JSON string built inside a `std.collections.String` when the user passes `--json`.

</div>
</aside>
{% endraw %}
