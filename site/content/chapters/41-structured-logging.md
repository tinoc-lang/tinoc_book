+++
title = "41. Structured Logging"
description = "Write level-filtered logs with optional colors, prefixes, and timestamps using std.log."
weight = 41

[extra]
part = 8
part_label = "Part VIII · Networking, Data Formats, Concurrency & Advanced Tooling"
short_label = "41. Structured Logging"
+++
{% raw %}
# Chapter 41: Structured Logging

Printing debug lines with `io.println` works for tiny scripts, but real services and CLI tools need log levels, component tags, and a way to quiet noisy output. `std.log` gives you a small level-based logger built on top of `std.fmt`, so `infof`, `warnf`, and `errf` work with any type that `std.fmt` formats.

You can use the default global logger for quick setup, or create separate `Logger` values for each subsystem (like `"http"` or `"db"`) with their own levels and prefixes.

## What `std.log` Gives You

- **Levels (`log.Level : u8`)**: `Trace = 0`, `Debug = 1`, `Info = 2`, `Warn = 3`, `Error = 4`, `Off = 5`.
  - Helpers: `.to_str()` (`"TRACE"`..`"OFF"`), `.short_str()` (`"TRC"`, `"DBG"`, `"INF"`, `"WRN"`, `"ERR"`, `"OFF"`), and `Level.from_str(s): Option(Level)` (ignores case and spaces, and accepts short aliases like `"dbg"`, `"warning"`, `"err"`, `"none"`).
- **`log.Logger` constructors**:
  - `Logger.stderr_logger()`: writes to `io.STDERR_FD`, level `Info`, automatic TTY color detection.
  - `Logger.stdout_logger()`: writes to `io.STDOUT_FD`, level `Info`, automatic TTY color detection.
  - `Logger.fd_logger(fd)`: writes to any file descriptor (such as a file or pipe), level `Info`, colors off.
- **Builder methods (return a modified copy without changing the original)**:
  - `.with_level(lvl)`, `.with_color(on)`, `.with_time(on)` (prepends Unix seconds), `.with_prefix(p)`.
- **Writing and testing methods**:
  - `.enabled(lvl): bool`, `.format_entry(&mut dst, lvl, msg)`, `.log_msg(lvl, msg)`, `.logf(lvl, tmpl, ...args)`.
  - Plain methods: `.trace(msg)`, `.debug(msg)`, `.info(msg)`, `.warn(msg)`, `.err(msg)`.
  - Formatted methods: `.tracef(...)`, `.debugf(...)`, `.infof(...)`, `.warnf(...)`, `.errf(...)`.
- **Global logger functions**:
  - Config: `set_level(lvl)`, `get_level()`, `set_color(on)`, `set_time(on)`, `set_prefix(p)`, `set_fd(fd)`.
  - Output: `trace`/`debug`/`info`/`warn`/`err` and `tracef`/`debugf`/`infof`/`warnf`/`errf`.

## Using the Global Logger

By default, the global logger writes to `stderr` (`fd = 2`) at `Level.Info` with colors and timestamps off. In the listing below, we redirect it to `stdout`, filter out `trace` and `debug`, and then raise verbosity by parsing `"  DBG  "` with `Level.from_str`.

**Listing 41.1: Global logger and level parsing (`code/ch41/01_basic_logging.tnc`)**

```tinoc
import std {
    io;
    log;
}

proc main(): i32 {
    // Route the global logger to stdout without color so output is easy to read
    log.set_fd(io.STDOUT_FD);
    log.set_color(false);
    log.set_level(log.Level.Info);

    log.trace("hidden trace");
    log.debug("hidden debug");
    log.info("service started");
    log.warnf("queue depth is {} (limit {})", 85, 100);
    log.errf("retry failed after {} attempts", 3);

    // Parse a level from config or environment text
    let parsed = log.Level.from_str("  DBG  ");
    if parsed.is_some() {
        let lvl = parsed.unwrap();
        log.set_level(lvl);
        log.debugf("level switched to {} ({})", lvl.to_str(), lvl.short_str());
    }
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch41/01_basic_logging.tnc
  ╭─[ debug · builtin ]
  ├─ front   39.33 ms  lex · parse · sema · codegen
  ├─ cc       7.20 ms  <jit>
  ╰─ ok      46.53 ms
[INFO] service started
[WARN] queue depth is 85 (limit 100)
[ERROR] retry failed after 3 attempts
[DEBUG] level switched to DEBUG (DBG)
```

## Custom Component Loggers and `format_entry`

Because `with_level`, `with_prefix`, `with_color`, and `with_time` return a new `Logger` value, you can create one base logger and derive component loggers from it without mutating the base.

**Listing 41.2: Per-component loggers and buffered formatting (`code/ch41/02_custom_logger.tnc`)**

```tinoc
import std {
    io;
    log;
    collections.string : String;
}

proc main(): i32 {
    // Build component-specific loggers using immutable builder chains
    let base = log.Logger.stdout_logger().with_color(false).with_level(log.Level.Debug);
    let http_log = base.with_prefix("http");
    let db_log = base.with_prefix("db").with_level(log.Level.Warn);

    http_log.debugf("GET /health -> {}", 200);
    http_log.info("request handled");

    // db_log filters out debug and info because its minimum level is Warn
    db_log.info("hidden db info");
    db_log.warnf("slow query took {} ms", 420);

    // Format a log entry directly into a String buffer (useful in unit tests)
    mut buf = String.init();
    defer buf.deinit();
    http_log.format_entry(&mut buf, log.Level.Error, "upstream timeout");
    io.print("buffered=");
    io.print(buf.as_str());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch41/02_custom_logger.tnc
  ╭─[ debug · builtin ]
  ├─ front   24.08 ms  lex · parse · sema · codegen
  ├─ cc       4.05 ms  <jit>
  ╰─ ok      28.13 ms
[DEBUG] http: GET /health -> 200
[INFO] http: request handled
[WARN] db: slow query took 420 ms
buffered=[ERROR] http: upstream timeout
```

## Summary

- `std.log` gives you six levels (`Trace`, `Debug`, `Info`, `Warn`, `Error`, `Off`) and `Level.from_str` for reading levels from CLI flags or environment variables.
- Use the global functions (`log.info`, `log.warnf`, `log.set_level`) for quick scripts, or build per-subsystem `Logger` structs with `.with_prefix(...)` and `.with_level(...)`.
- `Logger.stderr_logger()` and `Logger.stdout_logger()` enable ANSI colors automatically when attached to a TTY.
- Use `.format_entry(&mut buf, lvl, msg)` or `Logger.fd_logger(fd)` when you want to capture log lines in unit tests.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

1. Read a `LOG_LEVEL` environment variable with `os.env("LOG_LEVEL")`, parse it with `log.Level.from_str`, and fall back to `log.Level.Info` if it is missing or invalid.
2. Call `log.set_level(log.Level.Off)` in `01_basic_logging.tnc` and confirm nothing gets printed.
3. Turn timestamps on with `.with_time(true)` on `http_log` and inspect the `[unix_seconds]` prefix in the output.
4. Create a `Logger.fd_logger(fd)` that writes into an open file from `std.fs` and read the file back to verify the log lines.
5. Write a `#test` that calls `format_entry` on a prefixed logger and checks the exact string with `testing.expect_str_eq`.

</div>
</aside>

[Previous: Chapter 40](/chapters/40-concurrency-and-atomics/) | [Next: Chapter 42](/chapters/42-build-scripts-caching-and-workspaces/)
{% endraw %}
