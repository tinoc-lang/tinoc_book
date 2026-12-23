+++
title = "37. Working with JSON"
description = "Parse JSON into an Arena-backed tree, query values safely, write JSON with JsonWriter, and encode structs with reflection."
weight = 37

[extra]
part = 8
part_label = "Part VIII · Networking, Data Formats, Concurrency & Advanced Tooling"
short_label = "37. Working with JSON"
+++
{% raw %}
# Chapter 37: Working with JSON

JSON is the standard text format for web APIs and config files. In Tinoc, `std.json` stores parsed JSON trees inside a caller-owned `mem.Arena`, so you can parse a whole message and free it in one step with `defer arena.destroy()`.

You also get three ways to output JSON: `stringify` / `stringify_pretty` for a `JsonValue` tree, `JsonWriter` for streaming straight into a `String`, and `encode` / `encode_into` for turning Tinoc structs and enums into JSON with compile-time reflection.

## Types and Parsing (`std.json`)

- **Types**:
  - `JsonKind`: `Null`, `Bool`, `Int`, `Float`, `Str`, `Array`, `Object`.
  - `JsonErr`: `UnexpectedEof`, `UnexpectedToken`, `InvalidEscape`, `InvalidUnicode`, `InvalidNumber`, `MaxDepthExceeded`, `TrailingTokens`, `OutOfMemory`.
  - `JsonEntry`: `{ key: str, val: JsonValue }`.
  - `JsonValue`: holds `kind` and the payload fields (`bool_val`, `int_val`, `float_val`, `str_val`, `items: []JsonValue`, `entries: []JsonEntry`).
- **Parsing**:
  - `DEFAULT_MAX_DEPTH` (128).
  - `parse(&mut arena, src): JsonErr!JsonValue`.
  - `parse_with_depth(&mut arena, src, max_depth): JsonErr!JsonValue`.
  - Plain strings with no escapes are sliced straight from `src`, so they do not copy bytes.
- **Querying `JsonValue`**:
  - Constructors: `JsonValue.null()`, `from_bool`, `from_i64`, `from_f64`, `from_str`, `from_array`, `from_object`.
  - Checks: `.is_null()`, `.is_bool()`, `.is_int()`, `.is_float()`, `.is_number()`, `.is_str()`, `.is_array()`, `.is_object()`.
  - Typed accessors: `.as_bool()`, `.as_i64()`, `.as_f64()` (works on both `Int` and `Float`), `.as_str()`, `.as_array()`, `.as_object()`.
  - Collection helpers: `.len()`, `.at(idx)`, `.get(key)` (last value wins on duplicate keys), `.has(key)`, `.get_str(key)`, `.get_i64(key)`, `.get_f64(key)`, `.get_bool(key)`.
- **Formatting**:
  - `stringify(v): String`, `stringify_pretty(v, indent): String`.
  - `write_value(&mut dst, v)`, `write_value_pretty(&mut dst, v, indent)`, `write_escaped_str(&mut dst, s)`.

**Listing 37.1: Parsing, querying, pretty-printing, and depth limits (`code/ch37/01_json_parse_query.tnc`)**

```tinoc
import std {
    io;
    mem;
    collections.string : String;
    json : JsonValue, JsonKind, JsonErr, parse, parse_with_depth, stringify, stringify_pretty;
}

proc check_depth_limit(arena: &mut mem.Arena): void {
    let deep: str = "[[[[1]]]]";
    let deep_res: JsonErr!JsonValue = parse_with_depth(arena, deep, 2);
    let _ = deep_res catch -> e {
        io.printlnf("deep error={}", @error_name(e));
        return;
    };
}

proc main(): i32 {
    mut arena: mem.Arena = mem.Arena.create(mem.kb(8));
    defer arena.destroy();

    let src: str = "{\"app\":\"tinoc\",\"version\":1,\"score\":9.5,\"stable\":true,\"notes\":null,\"tags\":[\"fast\",\"small\"]}";
    let root: JsonValue = parse(&mut arena, src) catch -> e {
        io.printlnf("parse error: {}", @error_name(e));
        return 1;
    };

    let app: str = root.get_str("app").unwrap();
    let ver: i64 = root.get_i64("version").unwrap();
    let score: f64 = root.get_f64("score").unwrap();
    let stable: bool = root.get_bool("stable").unwrap();
    let notes_null: bool = root.get("notes").unwrap().is_null();
    let tags: JsonValue = root.get("tags").unwrap();
    let first_tag: str = tags.at(0).unwrap().as_str().unwrap();

    io.printlnf("is_object={} app={} ver={} score={} stable={}", root.kind == JsonKind.Object, app, ver, score, stable);
    io.printlnf("notes_null={} has_missing={} tags_len={} tag0={}", notes_null, root.has("missing"), tags.len(), first_tag);

    mut compact: String = stringify(root);
    defer compact.deinit();
    io.printlnf("compact={}", compact.as_str());

    mut pretty: String = stringify_pretty(root, 2);
    defer pretty.deinit();
    io.println("pretty:");
    io.println(pretty.as_str());

    // Enforce a low nesting limit with parse_with_depth
    check_depth_limit(&mut arena);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch37/01_json_parse_query.tnc
  ╭─[ debug · builtin ]
  ├─ front   33.78 ms  lex · parse · sema · codegen
  ├─ cc       5.49 ms  <jit>
  ╰─ ok      39.27 ms
is_object=true app=tinoc ver=1 score=9.5 stable=true
notes_null=true has_missing=false tags_len=2 tag0=fast
compact={"app":"tinoc","version":1,"score":9.5,"stable":true,"notes":null,"tags":["fast","small"]}
pretty:
{
  "app": "tinoc",
  "version": 1,
  "score": 9.5,
  "stable": true,
  "notes": null,
  "tags": [
    "fast",
    "small"
  ]
}
deep error=MaxDepthExceeded
```

## Streaming with `JsonWriter` and Reflection Encoding

When you do not need to build a `JsonValue` tree first, `JsonWriter` writes straight into a `String` buffer:

- `JsonWriter.init()` or `JsonWriter.init_in(alloc)`, `.deinit()`, `.as_str()`.
- Structure: `.begin_object()`, `.end_object()`, `.begin_array()`, `.end_array()`, `.key(k)`.
- Values: `.val_null()`, `.val_bool(b)`, `.val_i64(n)`, `.val_u64(n)`, `.val_f64(f)`, `.val_str(s)`.
- Object shortcuts: `.field_str(k, s)`, `.field_i64(k, n)`, `.field_u64(k, n)`, `.field_f64(k, f)`, `.field_bool(k, b)`, `.field_null(k)`.

For your own structs and enums, `encode(val): String` and `encode_into(&mut dst, val)` use compile-time reflection (`@fields_of` and `@field`). They support `JsonValue`, `str`, `String`, `bool`, `char`, integers, floats (`NaN` and `Infinity` become `null`), references, enums (as variant name strings), arrays/slices, `Option(T)` (`null` when empty), and structs.

**Listing 37.2: Streaming with `JsonWriter` and encoding structs (`code/ch37/02_json_write_and_encode.tnc`)**

```tinoc
import std {
    io;
    mem;
    option : Option;
    collections.string : String;
    json : JsonWriter, JsonValue, encode, encode_into, parse;
}

enum Status {
    Open,
    Done,
}

struct Task {
    pub id: i64;
    pub title: str;
    pub status: Status;
    pub retries: Option(i32);
}

proc main(): i32 {
    // 1. Stream JSON directly with JsonWriter
    mut w: JsonWriter = JsonWriter.init();
    defer w.deinit();

    w.begin_object();
    w.field_str("service", "worker");
    w.field_i64("port", 8080);
    w.field_bool("active", true);
    w.field_null("error");
    w.key("owners");
    w.begin_array();
    w.val_str("Prathmesh");
    w.val_str("Yash");
    w.end_array();
    w.end_object();

    io.printlnf("writer={}", w.as_str());

    // 2. Encode structs and enums using compile-time reflection
    let task: Task = .{
        .id = 42,
        .title = "write \"ch37\"",
        .status = Status.Done,
        .retries = Option(i32).none(),
    };
    mut encoded: String = encode(task);
    defer encoded.deinit();
    io.printlnf("encode={}", encoded.as_str());

    // 3. Encode a slice into an existing String buffer
    let nums: [3]i32 = [10, 20, 30];
    mut buf: String = String.from_str("nums=");
    defer buf.deinit();
    encode_into(&mut buf, nums[0..3]);
    io.println(buf.as_str());

    // 4. Re-parse encoded JSON to check it
    mut arena: mem.Arena = mem.Arena.create(mem.kb(4));
    defer arena.destroy();
    let parsed: JsonValue = parse(&mut arena, encoded.as_str()) catch -> e {
        io.printlnf("re-parse error: {}", @error_name(e));
        return 1;
    };
    io.printlnf("reparsed id={} status={}", parsed.get_i64("id").unwrap(), parsed.get_str("status").unwrap());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch37/02_json_write_and_encode.tnc
  ╭─[ debug · builtin ]
  ├─ front   32.13 ms  lex · parse · sema · codegen
  ├─ cc       5.30 ms  <jit>
  ╰─ ok      37.43 ms
writer={"service":"worker","port":8080,"active":true,"error":null,"owners":["Prathmesh","Yash"]}
encode={"id":42,"title":"write \"ch37\"","status":"Done","retries":null}
nums=[10,20,30]
reparsed id=42 status=Done
```

## Summary

- `std.json.parse` stores parsed data inside a `mem.Arena`, so you can free everything at once with `arena.destroy()`.
- Check `JsonValue` fields safely with `.get_*`, `.at`, `.has`, and `.is_*`.
- Use `parse_with_depth` when you parse untrusted input and want a lower nesting limit than `DEFAULT_MAX_DEPTH` (128).
- Use `JsonWriter` to stream JSON directly, or `encode` / `encode_into` to serialize structs, enums, slices, and `Option(T)` values.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

1. Parse `"{\"users\":[{\"name\":\"Ada\"},{\"name\":\"Bob\"}]}"` and print the second user's name.
2. Add a nested struct `Meta { pub version: i32; }` to `Task` in `02_json_write_and_encode.tnc` and check the encoded JSON.
3. Build a `JsonWriter` output that holds an array of three objects, then parse it back with `json.parse` and print `.len()`.
4. Call `json.parse` on `"{\"a\":1,\"a\":2}"` and check what `get_i64("a")` returns.
5. Pass `Option(i32).some(3)` in `Task.retries` and check that it encodes as `3` instead of `null`.

</div>
</aside>

[Previous: Chapter 36](/chapters/36-encodings-and-crypto/) | [Next: Chapter 38](/chapters/38-networking-tcp-and-udp/)
{% endraw %}
