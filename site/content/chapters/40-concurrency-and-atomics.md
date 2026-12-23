+++
title = "40. Concurrency and Atomics"
description = "Run threads safely with std.sync using Mutex, CondVar, Once, WaitGroup, Thread, AtomicI64, and AtomicBool."
weight = 40

[extra]
part = 8
part_label = "Part VIII · Networking, Data Formats, Concurrency & Advanced Tooling"
short_label = "40. Concurrency and Atomics"
+++
{% raw %}
# Chapter 40: Concurrency and Atomics

When you run more than one thread at the same time, two threads can touch the same variable and corrupt your data. `std.sync` wraps POSIX threads (`<pthread.h>`) in a small, explicit API so you can coordinate threads without data races.

`Mutex` and `CondVar` store their OS handles on the heap, so you can return them by value without breaking internal pointers. Always pair `init()` with `defer x.deinit()`, and pair `lock()` with `unlock()` (or `defer m.unlock()`).

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

You do not need to pass `-lpthread` by hand when importing `std.sync`. The module links it automatically.

</div>
</aside>

## What `std.sync` Gives You

- **Errors (`sync.SyncErr`)**: `InitFailed`, `LockFailed`, `Busy`, `Timeout`, `SpawnFailed`, `JoinFailed`, `OutOfMemory`.
- **Mutual exclusion (`sync.Mutex`)**: `Mutex.init(): SyncErr!Mutex`, `.lock()`, `.try_lock(): bool`, `.unlock()`, and `.deinit()`.
- **Condition variable (`sync.CondVar`)**: `CondVar.init(): SyncErr!CondVar`, `.wait(&mut mu)`, `.wait_timeout_ms(&mut mu, ms): bool`, `.signal()`, `.broadcast()`, and `.deinit()`. Always call `wait` inside a loop that checks your condition, because wakeups can happen early.
- **One-time setup (`sync.Once`)**: `Once.init(): SyncErr!Once`, `.call(f: proc(): void)`, `.is_done(): bool`, and `.deinit()`. Even if many threads call it at once, `f` runs at most one time.
- **Task counter (`sync.WaitGroup`)**: `WaitGroup.init(): SyncErr!WaitGroup`, `.add(delta: i64)`, `.done()`, `.wait()`, and `.deinit()`.
- **Threads (`sync.Thread`)**: `Thread.spawn(entry, arg): SyncErr!Thread`, `.join(): SyncErr!*mut void`, `.detach(): SyncErr!void`, and `Thread.sleep_ms(ms)`. Always either `join()` or `detach()` a spawned thread so its OS resources get cleaned up.
- **Thread-safe counters and flags**:
  - `sync.AtomicI64`: `AtomicI64.init(initial)`, `.load()`, `.store(val)`, `.fetch_add(delta)`, `.fetch_sub(delta)`, `.compare_exchange(expected, desired): bool`, and `.deinit()`.
  - `sync.AtomicBool`: `AtomicBool.init(initial)`, `.load()`, `.store(val)`, `.swap(val): bool`, `.compare_exchange(expected, desired): bool`, and `.deinit()`.

Note that `AtomicI64` and `AtomicBool` in `std.sync` use an internal `Mutex` to protect every operation, so they also need `defer x.deinit()`.

## Atomics, Mutex, and Once on One Thread

Before spawning worker threads, let's see how `AtomicI64`, `AtomicBool`, `Mutex`, and `Once` behave.

**Listing 40.1: Using `AtomicI64`, `AtomicBool`, `Mutex`, and `Once` (`code/ch40/01_atomics_and_mutex.tnc`)**

```tinoc
import std {
    io;
    sync;
}

mut g_setup_runs: i64 = 0;

proc run_setup(): void {
    g_setup_runs = g_setup_runs + 1;
}

proc main(): i32 {
    // 1. AtomicI64 counter operations
    mut count = sync.AtomicI64.init(10) catch -> e {
        io.printlnf("AtomicI64 error: {}", @error_name(e));
        return 1;
    };
    defer count.deinit();

    let prev_add = count.fetch_add(5);
    let prev_sub = count.fetch_sub(3);
    let swapped_ok = count.compare_exchange(12, 100);
    io.printlnf("prev_add={} prev_sub={} cas_ok={} value={}", prev_add, prev_sub, swapped_ok, count.load());

    // 2. AtomicBool flag operations
    mut ready = sync.AtomicBool.init(false) catch -> e {
        io.printlnf("AtomicBool error: {}", @error_name(e));
        return 1;
    };
    defer ready.deinit();

    let became_true = ready.compare_exchange(false, true);
    let old_flag = ready.swap(false);
    io.printlnf("became_true={} old_flag={} now={}", became_true, old_flag, ready.load());

    // 3. Mutex lock / try_lock / unlock
    mut mu = sync.Mutex.init() catch -> e {
        io.printlnf("Mutex error: {}", @error_name(e));
        return 1;
    };
    defer mu.deinit();

    let got = mu.try_lock();
    if got {
        io.printlnf("try_lock acquired={}", got);
        mu.unlock();
    }

    // 4. Once runs a setup proc at most one time
    mut once = sync.Once.init() catch -> e {
        io.printlnf("Once error: {}", @error_name(e));
        return 1;
    };
    defer once.deinit();

    once.call(run_setup);
    once.call(run_setup);
    io.printlnf("once done={} setup_runs={}", once.is_done(), g_setup_runs);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch40/01_atomics_and_mutex.tnc
  ╭─[ debug · builtin ]
  ├─ front   24.66 ms  lex · parse · sema · codegen
  ├─ cc       4.91 ms  <jit>
  ╰─ ok      29.57 ms
prev_add=10 prev_sub=15 cas_ok=true value=100
became_true=true old_flag=true now=false
try_lock acquired=true
once done=true setup_runs=1
```

Notice that `fetch_add` and `fetch_sub` return the **previous** value before the change. After `10 + 5 - 3 = 12`, `compare_exchange(12, 100)` matched `12` and changed it to `100`.

## Running Threads with a `WaitGroup`

Now let's spawn 4 threads that share one `WorkerCtx`. Each worker adds 25 to an `AtomicI64` counter and increments a `Mutex`-protected total 25 times, then calls `wg.done()`. When we wait and join all 4 threads, both totals equal `100`.

**Listing 40.2: Sharing work across 4 threads (`code/ch40/02_threads_and_waitgroup.tnc`)**

```tinoc
import std {
    io;
    sync;
}

struct WorkerCtx {
    atomic_total: *mut sync.AtomicI64;
    mu: *mut sync.Mutex;
    locked_total: *mut i64;
    wg: *mut sync.WaitGroup;
    iters: i64;
}

proc worker_job(arg: *mut void): *mut void {
    let ctx: *mut WorkerCtx = @cast(*mut WorkerCtx, arg);
    mut i: i64 = 0;
    while i < ctx.*.iters {
        ctx.*.atomic_total.*.fetch_add(1);

        ctx.*.mu.*.lock();
        ctx.*.locked_total.* = ctx.*.locked_total.* + 1;
        ctx.*.mu.*.unlock();

        i = i + 1;
    }
    ctx.*.wg.*.done();
    return nullptr;
}

proc main(): i32 {
    mut atomic_total = sync.AtomicI64.init(0) catch -> e {
        io.printlnf("Atomic init error: {}", @error_name(e));
        return 1;
    };
    defer atomic_total.deinit();

    mut mu = sync.Mutex.init() catch -> e {
        io.printlnf("Mutex init error: {}", @error_name(e));
        return 1;
    };
    defer mu.deinit();

    mut wg = sync.WaitGroup.init() catch -> e {
        io.printlnf("WaitGroup init error: {}", @error_name(e));
        return 1;
    };
    defer wg.deinit();

    mut locked_total: i64 = 0;
    mut ctx: WorkerCtx = .{
        .atomic_total = &raw mut atomic_total,
        .mu = &raw mut mu,
        .locked_total = &raw mut locked_total,
        .wg = &raw mut wg,
        .iters = 25,
    };

    let worker_count: usize = 4;
    wg.add(@cast(i64, worker_count));

    mut t0 = sync.Thread.spawn(worker_job, @cast(*mut void, &raw mut ctx)) catch {
        io.println("spawn failed");
        return 1;
    };
    mut t1 = sync.Thread.spawn(worker_job, @cast(*mut void, &raw mut ctx)) catch {
        io.println("spawn failed");
        return 1;
    };
    mut t2 = sync.Thread.spawn(worker_job, @cast(*mut void, &raw mut ctx)) catch {
        io.println("spawn failed");
        return 1;
    };
    mut t3 = sync.Thread.spawn(worker_job, @cast(*mut void, &raw mut ctx)) catch {
        io.println("spawn failed");
        return 1;
    };

    // Wait until all 4 workers call done(), then join each thread handle
    wg.wait();
    let _r0 = t0.join() catch nullptr;
    let _r1 = t1.join() catch nullptr;
    let _r2 = t2.join() catch nullptr;
    let _r3 = t3.join() catch nullptr;

    io.printlnf("workers={} iters_each={}", worker_count, ctx.iters);
    io.printlnf("atomic_total={}", atomic_total.load());
    io.printlnf("locked_total={}", locked_total);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch40/02_threads_and_waitgroup.tnc
  ╭─[ debug · builtin ]
  ├─ front   23.29 ms  lex · parse · sema · codegen
  ├─ cc       4.72 ms  <jit>
  ╰─ ok      28.01 ms
workers=4 iters_each=25
atomic_total=100
locked_total=100
```

Because Tinoc does not let you declare `let _` more than once in the same scope, we gave each join result its own name (`_r0` through `_r3`).

## Summary

- `std.sync` provides `Mutex`, `CondVar`, `Once`, `WaitGroup`, `Thread`, `AtomicI64`, and `AtomicBool` on top of POSIX threads.
- `-lpthread` is linked automatically when you import `std.sync`.
- Call `deinit()` on `Mutex`, `CondVar`, `Once`, `WaitGroup`, `AtomicI64`, and `AtomicBool` using `defer`.
- Always call `wg.add(n)` before starting workers, `wg.done()` when each worker finishes, and `join()` or `detach()` on every spawned `Thread`.
- Always check `CondVar` conditions inside a `while` loop because wakeups can happen early.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

1. In `01_atomics_and_mutex.tnc`, add a second `count.compare_exchange(12, 999)` call after `12` was already replaced with `100`. Verify that it returns `false` and leaves the value at `100`.
2. Change `02_threads_and_waitgroup.tnc` so `iters` is `1000` per worker and confirm both `atomic_total` and `locked_total` equal `4000`.
3. Add a `sync.Once` inside `WorkerCtx` and have every worker call `once.call(run_setup)`. Confirm the setup proc only runs once across all 4 threads.
4. Remove the `mu.lock()` / `mu.unlock()` calls around `locked_total` temporarily (keeping `atomic_total` safe) and run the program with `iters = 10000` to see how a data race loses updates. Then put the lock back.
5. Build a small `CondVar` test where a worker sleeps for `20` ms via `sync.Thread.sleep_ms(20)`, sets a `ready: bool` flag under a `Mutex`, and calls `cv.signal()` while the main thread waits in a `while !ready` loop.
6. Test `cv.wait_timeout_ms(&mut mu, 10)` without any signal and confirm it returns `false`.

</div>
</aside>

[Previous: Chapter 39](/chapters/39-http-clients-and-messages/) | [Next: Chapter 41](/chapters/41-structured-logging/)
{% endraw %}
