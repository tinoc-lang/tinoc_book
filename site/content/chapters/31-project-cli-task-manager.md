+++
title = "31. Mini-Project 1: CLI Task Manager"
description = "Build a multi-module CLI task manager in Tinoc using std.fs, std.string, std.collections, Err!T, defer, and errdefer."
weight = 31

[extra]
part = 7
part_label = "Part VII · Real Projects & Roadmap"
short_label = "31. Mini-Project 1: CLI Task Manager"
+++
{% raw %}
# Chapter 31: Mini-Project 1: CLI Task Manager

Up to now, you have learned every building block of Tinoc one piece at a time. In Part VII, we put those pieces together into real programs you can compile, test, and ship.

Our first project is a **multi-module CLI Task Manager** that stores tasks on disk in a simple pipe-separated file (`id|done|owner|title`), supports `add`, `done`, and `list` commands, and cleans up every byte of memory cleanly with `defer` and `errdefer`.

## Designing the Two-Module Architecture

Good systems programs keep **storage logic** separate from **terminal I/O**. We split the project into two files inside `code/ch31/`:

- **`mod_store.tnc` (Library module):** Defines `TaskErr`, `Task`, `TaskList`, and all Associated Procedures (`TaskList.init`, `TaskList.load_from_file`) and Receiver Procedures (`add`, `mark_done`, `completed_count`, `save_to_file`, `deinit`). It never prints to stdout.
- **`01_task_cli.tnc` (Executable):** Parses CLI arguments via `os.args`, resolves a cross-platform storage path using `os.temp_dir()` and `path.join`, calls `mod_store`, and prints formatted reports with `io.printlnf`.

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

Using `os.temp_dir()` keeps the demo safe on Linux, macOS, Windows, and Android Termux (where `/tmp` is not writable). In a real personal tool, you can swap that one line to read `os.env_or("HOME", ".")` instead.

</div>
</aside>

## Step 1: The Task Store Module (`mod_store.tnc`)

Notice how `TaskList.load_from_file` pairs `mut list = TaskList.init();` with **`errdefer list.deinit();`** on the very next line. If line 50 of a corrupted file returns `TaskErr.InvalidFormat`, Tinoc automatically frees all 49 `Task` items already pushed into `list` before returning the error.

**Listing 31.1: Task store library module (`code/ch31/mod_store.tnc`)**

```tinoc
import std {
    fs;
    string;
}
import std.collections : Vec, String;

pub enum TaskErr : error {
    NotFound,
    InvalidFormat,
    IoFailed,
}

pub struct Task {
    pub id: u32;
    pub done: bool;
    pub owner: String;
    pub title: String;
}

pub proc (t: &mut Task) deinit(): void {
    t.&.owner.deinit();
    t.&.title.deinit();
}

pub struct TaskList {
    pub items: Vec(Task);
    pub next_id: u32;
}

pub proc TaskList.init(): TaskList {
    return .{
        .items = Vec(Task).init(),
        .next_id = 1,
    };
}

pub proc (list: &mut TaskList) deinit(): void {
    let n: usize = list.&.items.len();
    for 0..n -> i {
        mut item: Task = list.&.items.at(i);
        item.deinit();
    }
    list.&.items.deinit();
}

pub proc (list: &mut TaskList) add(owner: str, title: str): u32 {
    let id: u32 = list.&.next_id;
    list.&.next_id += 1;
    list.&.items.push(Task {
        .id = id,
        .done = false,
        .owner = String.from_str(owner),
        .title = String.from_str(title),
    });
    return id;
}

pub proc (list: &mut TaskList) mark_done(id: u32): TaskErr!void {
    let n: usize = list.&.items.len();
    for 0..n -> i {
        mut item: Task = list.&.items.at(i);
        if item.id == id {
            item.done = true;
            list.&.items.set(i, item);
            return;
        }
    }
    return TaskErr.NotFound;
}

pub proc (list: &TaskList) completed_count(): usize {
    mut count: usize = 0;
    let n: usize = list.&.items.len();
    for 0..n -> i {
        if list.&.items.at(i).done {
            count += 1;
        }
    }
    return count;
}

pub proc (list: &TaskList) save_to_file(path: str): TaskErr!void {
    mut out = String.init();
    defer out.deinit();

    let n: usize = list.&.items.len();
    for 0..n -> i {
        let t: Task = list.&.items.at(i);
        out.push_u64(@cast(u64, t.id));
        out.push_byte('|');
        if t.done {
            out.push_byte('1');
        } else {
            out.push_byte('0');
        }
        out.push_byte('|');
        out.push_str(t.owner.as_str());
        out.push_byte('|');
        out.push_str(t.title.as_str());
        out.push_byte('\n');
    }

    fs.write_file(path, out.as_str()) catch {
        return TaskErr.IoFailed;
    };
    return;
}

pub proc TaskList.load_from_file(path: str): TaskErr!TaskList {
    mut raw: String = fs.read_to_string(path) catch {
        return TaskErr.IoFailed;
    };
    defer raw.deinit();

    mut list = TaskList.init();
    errdefer list.deinit();

    mut lines = string.lines(raw.as_str());
    loop {
        let opt_line = lines.next();
        if opt_line.is_none() {
            break;
        }
        let line: str = string.trim(opt_line.unwrap());
        if line.len == 0 {
            continue;
        }

        mut parts = string.split_byte(line, '|');
        let s_id = parts.next();
        let s_done = parts.next();
        let s_owner = parts.next();
        let s_title = parts.next();
        if s_id.is_none() or s_done.is_none() or s_owner.is_none() or s_title.is_none() {
            return TaskErr.InvalidFormat;
        }

        let id_u64: u64 = string.parse_u64(s_id.unwrap()) catch {
            return TaskErr.InvalidFormat;
        };
        let id: u32 = @cast(u32, id_u64);
        let done: bool = string.eq(s_done.unwrap(), "1");

        list.items.push(Task {
            .id = id,
            .done = done,
            .owner = String.from_str(s_owner.unwrap()),
            .title = String.from_str(s_title.unwrap()),
        });
        if id >= list.next_id {
            list.next_id = id + 1;
        }
    }
    return list;
}
```

## Step 2: The CLI Driver (`01_task_cli.tnc`)

When run with no arguments, `01_task_cli.tnc` executes a self-contained save-and-reload demo with tasks for Prathmesh, Yash, and Avi, then deletes its temporary database file. When passed CLI arguments (such as `tinoc run code/ch31/01_task_cli.tnc -- add Prathmesh "Write Appendix A"`), it operates directly on the persistent file.

**Listing 31.2: Multi-module CLI Task Manager (`code/ch31/01_task_cli.tnc`)**

```tinoc
import std {
    io;
    fs;
    os;
    mem;
    path;
    string;
}
import .mod_store : TaskList, TaskErr;

proc print_tasks(list: &TaskList): void {
    let n: usize = list.&.items.len();
    for 0..n -> i {
        let t = list.&.items.at(i);
        mut mark: str = "[ ]";
        if t.done {
            mark = "[x]";
        }
        io.printlnf("  #{} {} ({}) {}", t.id, mark, t.owner.as_str(), t.title.as_str());
    }
    io.printlnf("Progress: {}/{} completed", list.&.completed_count(), n);
}

proc run_demo(db_path: str): TaskErr!void {
    mut list = TaskList.init();
    defer list.deinit();

    let id1 = list.add("Prathmesh", "Ship Tinoc beta-v1.0-p1 book");
    let _id2 = list.add("Yash", "Benchmark std.collections HashMap");
    let _id3 = list.add("Avi", "Verify mobile Zola layout");
    try list.mark_done(id1);
    try list.save_to_file(db_path);

    mut reloaded = try TaskList.load_from_file(db_path);
    defer reloaded.deinit();

    io.printlnf("Saved and reloaded {} tasks from disk:", reloaded.items.len());
    print_tasks(&reloaded);
    return;
}

proc main(argc: c_int, argv: [*]c_str): c_int {
    mut args = os.args(argc, @cast([*][*]u8, argv));
    defer args.deinit();

    mut arena = mem.Arena.create(mem.kb(8));
    defer arena.destroy();
    let db_path: str = path.join(&mut arena, os.temp_dir(), "tinoc_ch31_tasks.db");

    if args.len() <= 1 {
        run_demo(db_path) catch -> e {
            io.eprintlnf("Task error: {}", @error_name(e));
            return 1;
        };
        fs.remove(db_path) catch {};
        return 0;
    }

    let cmd: str = args.at(1);
    mut list: TaskList = TaskList.init();
    if fs.exists(db_path) {
        list.deinit();
        list = TaskList.load_from_file(db_path) catch -> e {
            io.eprintlnf("Load error: {}", @error_name(e));
            return 1;
        };
    }
    defer list.deinit();

    if string.eq(cmd, "add") and args.len() >= 4 {
        let id = list.add(args.at(2), args.at(3));
        list.save_to_file(db_path) catch {
            io.eprintln("Failed to save tasks.");
            return 1;
        };
        io.printlnf("Added task #{} for {}", id, args.at(2));
    } else if string.eq(cmd, "done") and args.len() >= 3 {
        let id_u64 = string.parse_u64(args.at(2)) catch {
            io.eprintln("Invalid task id.");
            return 1;
        };
        list.mark_done(@cast(u32, id_u64)) catch -> e {
            io.eprintlnf("Cannot mark done: {}", @error_name(e));
            return 1;
        };
        list.save_to_file(db_path) catch {
            io.eprintln("Failed to save tasks.");
            return 1;
        };
        io.printlnf("Marked task #{} done.", id_u64);
    } else if string.eq(cmd, "list") {
        print_tasks(&list);
    } else {
        io.println("Usage: task_cli [add <owner> <title> | done <id> | list]");
    }
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch31/01_task_cli.tnc
  ╭─[ debug · gcc ]
  ├─ front   43.10 ms  lex · parse · sema · codegen
  ├─ cc     141.34 ms  .tinoc/bin/01_task_cli
  ╰─ ok     184.44 ms
Saved and reloaded 3 tasks from disk:
  #1 [x] (Prathmesh) Ship Tinoc beta-v1.0-p1 book
  #2 [ ] (Yash) Benchmark std.collections HashMap
  #3 [ ] (Avi) Verify mobile Zola layout
Progress: 1/3 completed
```

<aside class="callout callout-pro-tip">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/><path d="M9 18h6"/><path d="M10 22h4"/></svg><span>Pro Tip</span></div>
<div class="callout-body">

Try passing real CLI flags through `tinoc run` using `--`:
`tinoc run code/ch31/01_task_cli.tnc -- add Prathmesh "Finish Part VII"`
`tinoc run code/ch31/01_task_cli.tnc -- list`

</div>
</aside>

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

**Warm-Up**

1. Run `code/ch31/01_task_cli.tnc` with no arguments, then run it with `-- add Yash "Write tests"` and `-- list`.
2. Add a Receiver Procedure `pending_count(): usize` to `TaskList` in `mod_store.tnc` and print it inside `print_tasks`.
3. Add a fourth demo task in `run_demo` and mark two tasks done.
4. Print a friendly message `(no tasks yet)` in `print_tasks` when `list.&.items.len() == 0`.

**Practice**

5. Add a `remove(id: u32): TaskErr!void` Receiver Procedure to `TaskList` that calls `item.deinit()` before calling `items.remove(i)`.
6. Add a `filter_owner` CLI command (`-- filter Prathmesh`) that prints only tasks owned by a specific person using `string.eq_ignore_ascii_case`.
7. Add a `priority: u8` field (`1` = high, `2` = medium, `3` = low) to `Task` and update both `save_to_file` and `load_from_file`.
8. Reject task titles containing the `|` delimiter in `add` so saved rows can never corrupt the file format.

**Build It**

9. Add an `undo <id>` subcommand that sets `done = false` on an existing task and saves the file.
10. Add a `--db <path>` flag to `01_task_cli.tnc` so users can keep separate task lists for work and personal projects.
11. Write a `clear-done` subcommand that removes all completed tasks and prints how many were cleared.

**Challenge**

12. Write a `#test` block inside `mod_store.tnc` that creates a `TaskList`, saves it to a temp file, reloads it, and checks every field with `std.testing.expect_eq` and `expect_str_eq`.
13. Update `save_to_file` to write to `<path>.tmp` first and then call `fs.rename(tmp_path, path)` so a crash mid-write never leaves a half-written database file.

</div>
</aside>
{% endraw %}
