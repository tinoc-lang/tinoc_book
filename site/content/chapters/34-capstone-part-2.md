+++
title = "34. Capstone Project (Part 2): Testing and Shipping"
description = "Verify the Capstone engine with #test, std.testing, TrackingAllocator zero-leak checks, tinoc fmt, and optimized release builds."
weight = 34

[extra]
part = 7
part_label = "Part VII · Real Projects & Roadmap"
short_label = "34. Capstone Project (Part 2): Testing and Shipping"
+++
{% raw %}
# Chapter 34: Capstone Project (Part 2): Testing and Shipping

Writing code that *seems* to work on one input is only half the job. Before shipping a systems tool, you want three guarantees:

1. **Behavior is verified automatically** with `#test` procedures and `std.testing`.
2. **Memory has zero leaks** proven by wrapping `mem.heap_allocator()` in `mem.TrackingAllocator`.
3. **Code is formatted, type-checked, and built** in `--release` or `--fast` mode with clean C11/C23 output.

## Writing Leak-Checked `#test` Suites

Because `NoteIndex` from [Chapter 33](/chapters/33-capstone-part-1/) accepts any `mem.Allocator`, we can import `..ch33.mod_index` directly into our test file and hand every test a fresh `TrackingAllocator`. At the end of each test, `testing.expect_false(tracker.has_leaks())` and `testing.expect_eq(tracker.leaked_bytes(), 0)` fail the build immediately if even a single byte was forgotten!

**Listing 34.1: Capstone `#test` suite with zero-leak verification (`code/ch34/01_capstone_tests.tnc`)**

```tinoc
import std {
    io;
    mem;
    testing;
}
import std.collections : Vec;
import ..ch33.mod_index : NoteIndex;

#test "capstone index add and search"
proc test_index_search(): void {
    mut tracker = mem.TrackingAllocator.init(mem.heap_allocator());
    let ta: mem.Allocator = tracker.allocator();

    mut idx = NoteIndex.init_in(ta);
    let id1 = idx.add_note("Prathmesh", "compiler", "C11 and C23 codegen");
    let id2 = idx.add_note("Yash", "perf", "Zero-copy str slicing");
    let _id3 = idx.add_note("Avi", "compiler", "Zola syntax highlighting");

    testing.expect_eq(idx.count(), @cast(usize, 3));
    testing.expect_eq(id1, @cast(u32, 1));
    testing.expect_eq(id2, @cast(u32, 2));

    mut hits = Vec(u32).init_in(ta);
    let n_comp = idx.search_tag("COMPILER", &mut hits);
    testing.expect_eq(n_comp, @cast(usize, 2));
    testing.expect_eq(hits.at(0), @cast(u32, 1));
    testing.expect_eq(hits.at(1), @cast(u32, 3));
    hits.deinit();

    let found = testing.expect_some(idx.find_by_id(id2));
    testing.expect_str_eq(found.author.as_str(), "Yash");
    testing.expect_str_contains(found.body.as_str(), "Zero-copy");
    testing.expect_none(idx.find_by_id(999));

    idx.deinit();
    testing.expect_false(tracker.has_leaks());
    testing.expect_eq(tracker.leaked_bytes(), @cast(usize, 0));
}

#test "capstone text search zero leaks"
proc test_text_search_zero_leaks(): void {
    mut tracker = mem.TrackingAllocator.init(mem.heap_allocator());
    let ta: mem.Allocator = tracker.allocator();

    mut idx = NoteIndex.init_in(ta);
    idx.add_note("Prathmesh", "release", "Tag beta-v1.0-p1 release");
    idx.add_note("Avi", "docs", "Verify mobile layout");

    mut out = Vec(u32).init_in(ta);
    let hits = idx.search_text("Prathmesh", &mut out);
    testing.expect_eq(hits, @cast(usize, 1));
    out.deinit();
    idx.deinit();

    testing.expect_false(tracker.has_leaks());
    testing.expect_eq(tracker.leaked_count(), @cast(usize, 0));
}

proc main(): i32 {
    mut tracker = mem.TrackingAllocator.init(mem.heap_allocator());
    let ta: mem.Allocator = tracker.allocator();

    mut idx = NoteIndex.init_in(ta);
    idx.add_note("Prathmesh", "release", "Ship tncnotes v1.0");
    idx.add_note("Yash", "qa", "Run tinoc test --all");
    let total = idx.count();
    let peak = tracker.peak_bytes;
    idx.deinit();

    @assert(!tracker.has_leaks());
    io.printlnf("Capstone verification passed: {} notes indexed, peak={} bytes, leaks={}",
        total, peak, tracker.leaked_bytes());
    return 0;
}
```

Exact terminal output (`tinoc test code/ch34/01_capstone_tests.tnc`):

```text
tinoc[TEST]: code/ch34/01_capstone_tests.tnc
  ├─ ✓ capstone index add and search          0.02 ms
  ├─ ✓ capstone text search zero leaks        0.00 ms
  ╰─ ok  2/2 passed (0.07 ms)
```

Exact terminal output (`tinoc run code/ch34/01_capstone_tests.tnc`):

```text
tinoc[RUN]: code/ch34/01_capstone_tests.tnc
  ╭─[ debug · gcc ]
  ├─ front   35.79 ms  lex · parse · sema · codegen
  ├─ cc      81.43 ms  .tinoc/bin/01_capstone_tests
  ╰─ ok     117.22 ms
Capstone verification passed: 2 notes indexed, peak=1474 bytes, leaks=0
```

## Adding the `tncnotes` CLI Entry Point

Now that the index engine is verified with zero leaks, we can wire up a standalone CLI entry point that parses command-line arguments with `os.args` and runs `list`, `tag`, or `find` against `NoteIndex`.

**Listing 34.2: Capstone `tncnotes` CLI entry point (`code/ch34/02_capstone_cli.tnc`)**

```tinoc
import std {
    io;
    mem;
    os;
}
import std.collections : Vec;
import std.string as str_util;
import ..ch33.mod_index : NoteIndex;

proc print_usage(): void {
    io.println("Usage: tncnotes <list | tag <name> | find <text>>");
}

proc main(argc: c_int, argv: [*]c_str): c_int {
    mut tracker = mem.TrackingAllocator.init(mem.heap_allocator());
    let ta: mem.Allocator = tracker.allocator();

    mut idx = NoteIndex.init_in(ta);
    defer idx.deinit();

    // Seed sample notes so the CLI runs standalone out of the box
    idx.add_note("Prathmesh", "compiler", "C11 and C23 codegen");
    idx.add_note("Yash", "perf", "Zero-copy str slicing");
    idx.add_note("Avi", "compiler", "Book site build pipeline");

    mut cli_args = os.args(@cast(i32, argc), @cast([*][*]u8, argv));
    defer cli_args.deinit();

    mut cmd: str = "list";
    mut query: str = "";
    if cli_args.len() >= 2 {
        cmd = cli_args.at(1);
    }
    if cli_args.len() >= 3 {
        query = cli_args.at(2);
    }

    if str_util.eq(cmd, "list") {
        io.printlnf("tncnotes: {} notes", idx.count());
        let notes = idx.notes.as_slice();
        mut i: usize = 0;
        while i < notes.len {
            let n = notes[i];
            io.printlnf("  #{} [{}] {}: {}", n.id, n.tag.as_str(), n.author.as_str(), n.body.as_str());
            i = i + 1;
        }
    } else if str_util.eq(cmd, "tag") {
        mut hits = Vec(u32).init_in(ta);
        defer hits.deinit();
        let count = idx.search_tag(query, &mut hits);
        io.printlnf("tag '{}' -> {} match(es)", query, count);
        mut i: usize = 0;
        while i < hits.len() {
            let found = idx.find_by_id(hits.at(i)).unwrap();
            io.printlnf("  #{} {}: {}", found.id, found.author.as_str(), found.body.as_str());
            i = i + 1;
        }
    } else if str_util.eq(cmd, "find") {
        mut hits = Vec(u32).init_in(ta);
        defer hits.deinit();
        let count = idx.search_text(query, &mut hits);
        io.printlnf("find '{}' -> {} match(es)", query, count);
    } else {
        print_usage();
        return 1;
    }

    return 0;
}
```

Exact terminal output (`tinoc run code/ch34/02_capstone_cli.tnc`):

```text
tinoc[RUN]: code/ch34/02_capstone_cli.tnc
  ╭─[ debug · builtin ]
  ├─ front   55.14 ms  lex · parse · sema · codegen
  ├─ cc       8.21 ms  <jit>
  ╰─ ok      63.35 ms
tncnotes: 3 notes
  #1 [compiler] Prathmesh: C11 and C23 codegen
  #2 [perf] Yash: Zero-copy str slicing
  #3 [compiler] Avi: Book site build pipeline
```

## The Pre-Release Shipping Checklist

Before tagging a release or pushing to CI, run this exact five-command pipeline:

```sh
# 1. Verify formatting matches modern style
tinoc fmt --check src/

# 2. Run all #test procedures across imported modules
tinoc test --all

# 3. Verify strict C23 header/ABI compatibility (optional)
tinoc check --c23

# 4. Build an optimized release binary (-O2 -DNDEBUG)
tinoc build --release -o tinoc-out/tncnotes

# 5. Inspect peak performance or ship a -O3 build if needed
tinoc build --fast -o tinoc-out/tncnotes-fast
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Want to ship your Tinoc tool to a machine that does not even have `tinoc` installed? Run `tinoc emit src/main.tnc -o tncnotes.c`! The generated C11 file compiles with any standard `cc`, `gcc`, or `clang` compiler.

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `tinoc test code/ch34/01_capstone_tests.tnc` and then filter to just one test with `--filter zero`.
2. Temporarily comment out `hits.deinit();` in `test_index_search` and run `tinoc test` to watch `TrackingAllocator` catch the leak immediately, then restore it!
3. Print `tracker.alloc_count` and `tracker.free_count` inside `main()` and verify they match.
4. Run `tinoc fmt --check code/ch34/01_capstone_tests.tnc` to check formatting.

**Practice**

5. Add a third `#test "empty index search"` verifying that searching an empty `NoteIndex` returns `0` hits and leaks `0` bytes.
6. Add a `#test` that inserts 100 notes in a loop, searches for a tag, verifies the exact hit count, and asserts `!tracker.has_leaks()`.
7. Build `code/ch34/01_capstone_tests.tnc` with `--release` and compare its binary size against `--debug`.
8. Emit the C11 source with `tinoc emit code/ch34/01_capstone_tests.tnc -o /tmp/capstone.c` (or inside your temp folder) and inspect how `NoteIndex` compiles to plain C structs and functions.

**Build It**

9. Write a small POSIX shell CI script `scripts/ci.sh` that runs `tinoc fmt --check`, `tinoc test --all`, and `tinoc build --release`, exiting non-zero on any failure.
10. Add a `#test` using `mem.FixedBufferAllocator` backed by a `[4096]u8` stack array to verify `NoteIndex` runs with **zero OS heap syscalls** for small note sets.
11. Add a stress benchmark in `main()` using `time.Stopwatch` that indexes 1,000 notes and times 100 tag searches.

**Challenge**

12. Write a `#test` for `mod_store.tnc` from [Chapter 31](/chapters/31-project-cli-task-manager/) that tests `TaskErr.InvalidFormat` on a deliberately corrupted file and confirms `errdefer` leaves zero leaks.
13. Create a GitHub Actions workflow `.github/workflows/ci.yml` that builds `tinoc` from `https://github.com/tinoc-lang/tinoc_compiler.git`, runs `tinoc test --all`, and uploads the `--release` binary artifact.

</div>
</aside>
{% endraw %}
