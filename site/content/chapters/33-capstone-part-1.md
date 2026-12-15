+++
title = "33. Capstone Project (Part 1): Architecture and Core Engine"
description = "Design a shippable Tinoc project (tncnotes) with tinoc.tncc layout, clean module boundaries, and custom mem.Allocator injection."
weight = 33

[extra]
part = 7
part_label = "Part VII · Real Projects & Roadmap"
short_label = "33. Capstone Project (Part 1): Architecture and Core Engine"
+++
{% raw %}
# Chapter 33: Capstone Project (Part 1): Architecture and Core Engine

In Chapters 33 and 34, we build our capstone project: **`tncnotes`** — a fast, leak-checked note and tag search engine built the Tinoc way.

In **Part 1 (this chapter)**, we design the project layout (`tinoc.tncc`) and build the **allocator-injected core engine** (`mod_index.tnc` + `01_capstone_engine.tnc`). In **[Chapter 34](/chapters/34-capstone-part-2/)**, we will write a full `#test` suite with `TrackingAllocator` to prove **zero memory leaks** and compile an optimized release binary.

## Project Layout and `tinoc.tncc`

If you initialize `tncnotes` as a standalone project (`tinoc new tncnotes`), its folder structure looks like this:

```text
tncnotes/
├── tinoc.tncc
└── src/
    ├── main.tnc         # CLI entry point
    ├── mod_index.tnc    # Core allocator-injected NoteIndex engine
    └── tests.tnc        # #test suite with TrackingAllocator
```

Here is the matching `tinoc.tncc` manifest:

```jsonc
{
    package: {
        name: "tncnotes",
        version: "1.0.0",
        min_tinoc_version: "beta-v1.0-p1",
        kind: "bin",
        entry: "src/main.tnc",
    },
    build: {
        c_std: "c11",
        out_dir: "tinoc-out",
        links: [],
        c_flags: [],
    },
    fmt: {
        style: "modern",
        ignore: ["tinoc-out", ".tinoc"],
    },
    deps: {},
}
```

## Why Allocator Injection Matters

Instead of hard-coding the global heap inside `NoteIndex`, we pass `alloc: mem.Allocator` into **`NoteIndex.init_in(alloc)`** and store it on the struct. Every `Vec` and `String` owned by `NoteIndex` is created with `.init_in(alloc)` / `.from_str_in(alloc, ...)`.

That one design decision pays off immediately:
- In production, callers pass `mem.heap_allocator()` (or an `Arena`).
- In tests ([Chapter 34](/chapters/34-capstone-part-2/)), callers pass `tracker.allocator()` from `mem.TrackingAllocator` and mathematically verify **zero leaked bytes**!

## Step 1: The Core Engine (`mod_index.tnc`)

**Listing 33.1: Allocator-injected `NoteIndex` core engine (`code/ch33/mod_index.tnc`)**

```tinoc
import std {
    mem;
    string;
    option;
}
import std.collections : Vec, String;

pub struct Note {
    pub id: u32;
    pub author: String;
    pub tag: String;
    pub body: String;
}

pub proc (n: &mut Note) deinit(): void {
    n.&.author.deinit();
    n.&.tag.deinit();
    n.&.body.deinit();
}

pub struct NoteIndex {
    pub alloc: mem.Allocator;
    pub notes: Vec(Note);
    pub next_id: u32;
}

pub proc NoteIndex.init_in(alloc: mem.Allocator): NoteIndex {
    return .{
        .alloc = alloc,
        .notes = Vec(Note).init_in(alloc),
        .next_id = 1,
    };
}

pub proc (idx: &mut NoteIndex) deinit(): void {
    let n: usize = idx.&.notes.len();
    for 0..n -> i {
        mut note = idx.&.notes.at(i);
        note.deinit();
    }
    idx.&.notes.deinit();
}

pub proc (idx: &mut NoteIndex) add_note(author: str, tag: str, body: str): u32 {
    let id: u32 = idx.&.next_id;
    idx.&.next_id += 1;
    idx.&.notes.push(Note {
        .id = id,
        .author = String.from_str_in(idx.&.alloc, author),
        .tag = String.from_str_in(idx.&.alloc, tag),
        .body = String.from_str_in(idx.&.alloc, body),
    });
    return id;
}

pub proc (idx: &NoteIndex) count(): usize {
    return idx.&.notes.len();
}

pub proc (idx: &NoteIndex) find_by_id(id: u32): option.Option(Note) {
    let n: usize = idx.&.notes.len();
    for 0..n -> i {
        let note = idx.&.notes.at(i);
        if note.id == id {
            return option.Option(Note).some(note);
        }
    }
    return option.Option(Note).none();
}

pub proc (idx: &NoteIndex) search_tag(tag: str, out_ids: &mut Vec(u32)): usize {
    mut matches: usize = 0;
    let n: usize = idx.&.notes.len();
    for 0..n -> i {
        let note = idx.&.notes.at(i);
        if string.eq_ignore_ascii_case(note.tag.as_str(), tag) {
            out_ids.&.push(note.id);
            matches += 1;
        }
    }
    return matches;
}

pub proc (idx: &NoteIndex) search_text(query: str, out_ids: &mut Vec(u32)): usize {
    mut matches: usize = 0;
    let n: usize = idx.&.notes.len();
    for 0..n -> i {
        let note = idx.&.notes.at(i);
        if string.contains(note.body.as_str(), query) or string.contains(note.author.as_str(), query) {
            out_ids.&.push(note.id);
            matches += 1;
        }
    }
    return matches;
}
```

## Step 2: Running the Core Engine (`01_capstone_engine.tnc`)

Notice how `search_tag` and `search_text` write matching IDs into a caller-supplied `out_ids: &mut Vec(u32)`. Passing an output buffer lets the caller reuse the same `Vec` across many searches with zero extra allocations.

**Listing 33.2: Capstone engine driver (`code/ch33/01_capstone_engine.tnc`)**

```tinoc
import std {
    io;
    mem;
}
import std.collections : Vec;
import .mod_index : NoteIndex;

proc main(): i32 {
    let heap: mem.Allocator = mem.heap_allocator();
    mut index = NoteIndex.init_in(heap);
    defer index.deinit();

    index.add_note("Prathmesh", "compiler", "Add extern import namespace support in beta-v1.0-p1");
    index.add_note("Yash", "perf", "Benchmark Arena scratch checkpoints vs heap");
    index.add_note("Avi", "web", "Switch book site to lightweight Zola build");
    index.add_note("Prathmesh", "perf", "Verify zero leaks with TrackingAllocator");

    mut perf_ids = Vec(u32).init_in(heap);
    defer perf_ids.deinit();
    let perf_hits = index.search_tag("PERF", &mut perf_ids);

    io.printlnf("Indexed {} notes | tag 'PERF' hits: {}", index.count(), perf_hits);
    for 0..perf_ids.len() -> i {
        let opt = index.find_by_id(perf_ids.at(i));
        if opt.is_some() {
            let note = opt.unwrap();
            io.printlnf("  #{} [{}] {} — {}", note.id, note.tag.as_str(), note.author.as_str(), note.body.as_str());
        }
    }

    mut text_ids = Vec(u32).init_in(heap);
    defer text_ids.deinit();
    let zola_hits = index.search_text("Zola", &mut text_ids);
    io.printlnf("Text query 'Zola' hits: {} (note #{})", zola_hits, text_ids.at(0));
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch33/01_capstone_engine.tnc
  ╭─[ debug · gcc ]
  ├─ front   31.06 ms  lex · parse · sema · codegen
  ├─ cc     136.01 ms  .tinoc/bin/01_capstone_engine
  ╰─ ok     167.08 ms
Indexed 4 notes | tag 'PERF' hits: 2
  #2 [perf] Yash — Benchmark Arena scratch checkpoints vs heap
  #4 [perf] Prathmesh — Verify zero leaks with TrackingAllocator
Text query 'Zola' hits: 1 (note #3)
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Notice that `find_by_id` returns `Option(Note)` by value (which copies the `String` struct headers pointing to the index's memory — callers must **not** call `.deinit()` on the returned copy!). In a larger engine, you can return `*Note` or `Option(usize)` (the slot index) to make borrowing ownership even more explicit.

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `code/ch33/01_capstone_engine.tnc` and add two more notes for Prathmesh, Yash, or Avi.
2. Add a `search_author(author: str, out_ids: &mut Vec(u32)): usize` Receiver Procedure to `NoteIndex`.
3. Reuse a single `mut hits = Vec(u32).init_in(heap);` across both `search_tag` and `search_text` by calling `hits.clear()` between queries.
4. Change `01_capstone_engine.tnc` to back `NoteIndex` with a `mem.Arena` (`arena.allocator()`) instead of `mem.heap_allocator()`.

**Practice**

5. Add a `delete_note(id: u32): bool` Receiver Procedure to `NoteIndex` that frees the removed `Note`'s strings via `note.deinit()` before removing it from `notes`.
6. Add a `created_ts: i64` field to `Note` populated automatically with `time.unix_secs()` inside `add_note`.
7. Add a `count_by_tag(tag: str): usize` helper that counts matching notes without needing an `out_ids` vector.
8. Add a `StrPool` ([Chapter 25](/chapters/25-standard-collections/)) to `NoteIndex` to intern repeated `tag` strings into compact `u32` IDs.

**Build It**

9. Add `save_notes(path: str)` and `load_notes(alloc: mem.Allocator, path: str)` procedures to persist `NoteIndex` to disk using `std.fs`.
10. Build a CLI wrapper around `NoteIndex` supporting `add`, `tag <name>`, `find <query>`, and `list`.
11. Support multiple comma-separated tags per note (e.g., `"compiler,perf"`) using `string.split_byte(note.tag.as_str(), ',')`.

**Challenge**

12. Add a secondary inverted index (`HashMap(str, Vec(u32))`) mapping each tag directly to its note IDs for O(1) tag lookups.
13. Move `mod_index.tnc` into a standalone `tinoc new tncnotes` project with a `tinoc.tncc` manifest and verify `tinoc build --release` produces a native binary in `tinoc-out/`.

</div>
</aside>
{% endraw %}
