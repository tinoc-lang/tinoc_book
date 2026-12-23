+++
title = "39. HTTP Clients and Messages"
description = "Parse URLs, manage HTTP headers, format and parse HTTP/1.1 messages, decode chunked bodies, and use std.http.Client."
weight = 39

[extra]
part = 8
part_label = "Part VIII · Networking, Data Formats, Concurrency & Advanced Tooling"
short_label = "39. HTTP Clients and Messages"
+++
{% raw %}
# Chapter 39: HTTP Clients and Messages

In [Chapter 38](/chapters/38-networking-tcp-and-udp/), we looked at raw TCP and UDP sockets. When two programs talk over the web, they usually speak HTTP/1.1 on top of TCP.

Tinoc puts its HTTP/1.1 tools in `std.http`. It is written in pure Tinoc on top of `std.net`, and every type that owns heap memory has a `deinit()` method so you can free it cleanly with `defer`.

## What `std.http` Gives You

`std.http` re-exports four submodules (`url`, `headers`, `message`, and `client`):

- **Errors (`http.HttpErr`)**: `InvalidUrl`, `InvalidMethod`, `InvalidStatus`, `InvalidHeader`, `InvalidRequest`, `InvalidResponse`, `InvalidChunk`, `UnsupportedScheme`, `BodyTooLarge`, `ConnectionFailed`, `IoFailed`.
- **URLs (`http.Url`)**: `Url.parse(raw)` splits `http://`, `https://`, `ws://`, and `wss://` URLs into `scheme`, `host`, `port`, `has_port`, `path`, `query`, and `fragment` slices. It borrows from the input string, so it does not allocate. Helper methods include `.effective_port()` (returns the explicit port, or `80`/`443` by default), `.request_target()`, and `.to_string()`.
- **Headers (`http.Header` and `http.Headers`)**: `Headers.init()`, `.deinit()`, `.len()`, `.is_empty()`, `.clear()`, `.get(name)`, `.has(name)`, `.add(name, value)` (keeps duplicate headers like `Set-Cookie`), `.set(name, value)` (replaces existing matches), `.remove(name)`, `.write_to(&mut dst)`, and `.parse_header_line(line)`. Name matching ignores ASCII letter case, and `parse_header_line` rejects CR/LF bytes to block header injection.
- **Methods and status codes**: `Method` (`Get`, `Post`, `Put`, `Patch`, `Delete`, `Head`, `Options`) with `.to_str()` and `Method.from_str(s)`. Common constants include `STATUS_OK`, `STATUS_CREATED`, `STATUS_NO_CONTENT`, `STATUS_MOVED_PERMANENTLY`, `STATUS_FOUND`, `STATUS_BAD_REQUEST`, `STATUS_UNAUTHORIZED`, `STATUS_FORBIDDEN`, `STATUS_NOT_FOUND`, `STATUS_METHOD_NOT_ALLOWED`, `STATUS_TOO_MANY_REQUESTS`, `STATUS_INTERNAL_SERVER_ERROR`, `STATUS_BAD_GATEWAY`, and `STATUS_SERVICE_UNAVAILABLE`, plus `reason_phrase(code)` and `is_success(code)`.
- **Messages (`http.Request` and `http.Response`)**:
  - `Request.init(method, target)` with `.set_header(name, value)`, `.set_body_str(text)`, `.set_body_bytes(data)`, `.format_http1(host)`, and `.deinit()`.
  - `Response.init(status)`, `Response.ok_text(text)`, `Response.ok_json(json_text)` with `.body_str()`, `.is_ok()`, `.format_http1()`, and `.deinit()`.
  - `parse_request(raw: []u8): HttpErr!Request`, `parse_response(raw: []u8): HttpErr!Response`, and `decode_chunked(raw: []u8): HttpErr!Vec(u8)`.
- **Multipart forms (`http.MultipartBuilder`)**: `MultipartBuilder.init(boundary)` with `.add_field(name, value)`, `.add_file(name, filename, content_type, data)`, `.content_type()`, `.finish(): Vec(u8)`, and `.deinit()`.
- **HTTP/1.1 client (`http.Client`)**: `Client.init()` (defaults to a 10,000 ms timeout and user agent `"tinoc-http/1.0"`), `.with_timeout_ms(ms)`, `.send(url_str, &req)`, `.get(url_str)`, `.post_json(url_str, json_body)`, `.post_bytes(url_str, content_type, body)`, and top-level helpers `http.get(url_str)` and `http.post_json(url_str, json_body)`.

<aside class="callout callout-note">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/></svg><span>Note</span></div>
<div class="callout-body">

`std.http.Client` only supports plain `http://` over TCP because it does not bundle TLS. If you pass an `https://`, `ws://`, or `wss://` URL to `Client.send`, `Client.get`, `Client.post_json`, `http.get`, or `http.post_json`, it returns `HttpErr.UnsupportedScheme`.

</div>
</aside>

## Parsing URLs, Headers, and Requests

You can build, format, and parse HTTP/1.1 messages completely offline. That makes it easy to test your request logic without a live server.

**Listing 39.1: URLs, headers, requests, and chunked decoding (`code/ch39/01_url_headers_and_messages.tnc`)**

```tinoc
import std {
    io;
    http;
    collections;
}

proc main(): i32 {
    // 1. Parse a URL without allocating memory
    let u = http.Url.parse("http://api.example.com:8080/items?page=2#top") catch -> e {
        io.printlnf("URL error: {}", @error_name(e));
        return 1;
    };
    mut target = u.request_target();
    defer target.deinit();

    io.printlnf("scheme={} host={} port={}", u.scheme, u.host, u.effective_port());
    io.printlnf("target={} fragment={}", target.as_str(), u.fragment);

    // 2. Build headers with case-insensitive lookup
    mut hdrs = http.Headers.init();
    defer hdrs.deinit();
    hdrs.set("Content-Type", "application/json");
    hdrs.add("X-Tag", "one");
    hdrs.add("X-Tag", "two");
    hdrs.parse_header_line("Accept:   application/json  ") catch -> e {
        io.printlnf("Header error: {}", @error_name(e));
        return 1;
    };
    io.printlnf("content-type={} headers={}", hdrs.get("content-type").unwrap_or(""), hdrs.len());

    // 3. Build and format an HTTP/1.1 request
    mut req = http.Request.init(http.Method.Post, target.as_str());
    defer req.deinit();
    req.set_header("Content-Type", "application/json");
    req.set_body_str("{\"name\":\"tinoc\"}");

    mut wire = req.format_http1("api.example.com:8080");
    defer wire.deinit();
    io.printlnf("wire bytes={}", wire.len());

    // 4. Parse the wire bytes back into a Request
    mut parsed = http.parse_request(wire.as_bytes()) catch -> e {
        io.printlnf("Parse request error: {}", @error_name(e));
        return 1;
    };
    defer parsed.deinit();
    io.printlnf("parsed method={} target={} body_len={}", parsed.method.to_str(), parsed.target.as_str(), parsed.body.len());

    // 5. Decode a chunked HTTP/1.1 body
    let chunked: str = "5\r\nhello\r\n6\r\n world\r\n0\r\n\r\n";
    mut decoded = http.decode_chunked(chunked.ptr[0..chunked.len]) catch -> e {
        io.printlnf("Chunk error: {}", @error_name(e));
        return 1;
    };
    defer decoded.deinit();
    io.printlnf("decoded={}", @cast(str, decoded.as_slice()));
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch39/01_url_headers_and_messages.tnc
  ╭─[ debug · builtin ]
  ├─ front   70.53 ms  lex · parse · sema · codegen
  ├─ cc      12.01 ms  <jit>
  ╰─ ok      82.55 ms
scheme=http host=api.example.com port=8080
target=/items?page=2 fragment=top
content-type=application/json headers=4
wire bytes=127
parsed method=POST target=/items?page=2 body_len=16
decoded=hello world
```

Notice how `hdrs.add("X-Tag", ...)` kept both values, so `headers=4` instead of 3. And `hdrs.get("content-type")` matched `"Content-Type"` even though the case was different.

## Responses, Multipart Bodies, and the `https://` Limit

Next, let's build a JSON response, create a `multipart/form-data` body, and check what `http.Client` returns for an `https://` URL.

**Listing 39.2: Responses, `MultipartBuilder`, and `UnsupportedScheme` (`code/ch39/02_http_client_note.tnc`)**

```tinoc
import std {
    io;
    http;
}

proc main(): i32 {
    // 1. Format and parse a JSON HTTP/1.1 response offline
    mut resp = http.Response.ok_json("{\"ok\":true}");
    defer resp.deinit();

    mut wire = resp.format_http1();
    defer wire.deinit();

    mut parsed = http.parse_response(wire.as_bytes()) catch -> e {
        io.printlnf("Parse response error: {}", @error_name(e));
        return 1;
    };
    defer parsed.deinit();
    io.printlnf("status={} ({}) ok={} body={}", parsed.status, http.reason_phrase(parsed.status), parsed.is_ok(), parsed.body_str());

    // 2. Build a multipart/form-data body
    mut mb = http.MultipartBuilder.init("tinoc-bound");
    defer mb.deinit();
    mb.add_field("author", "Prathmesh");
    let note: str = "hello";
    mb.add_file("file", "note.txt", "text/plain", note.ptr[0..note.len]);

    mut ct = mb.content_type();
    defer ct.deinit();
    mut body = mb.finish();
    defer body.deinit();
    io.printlnf("multipart ct={}", ct.as_str());
    io.printlnf("multipart bytes={}", body.len());

    // 3. std.http.Client does not include TLS, so https:// returns UnsupportedScheme
    let client = http.Client.init().with_timeout_ms(3000);
    mut _tls = client.get("https://example.com/secure") catch -> e {
        io.printlnf("https error={}", @error_name(e));
        return 0;
    };
    _tls.deinit();
    return 1;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch39/02_http_client_note.tnc
  ╭─[ debug · builtin ]
  ├─ front   42.57 ms  lex · parse · sema · codegen
  ├─ cc       7.61 ms  <jit>
  ╰─ ok      50.18 ms
status=200 (OK) ok=true body={"ok":true}
multipart ct=multipart/form-data; boundary=tinoc-bound
multipart bytes=208
https error=UnsupportedScheme
```

## Summary

- `std.http` handles URL parsing, case-insensitive headers, HTTP/1.1 requests and responses, chunked bodies, multipart bodies, and plain HTTP/1.1 client calls.
- `Url.parse` borrows slices from the input string and uses default port `80` or `443` when no port is given.
- `Headers.add` keeps duplicate headers, while `Headers.set` replaces existing matches.
- `Request.format_http1` and `Response.format_http1` add `Content-Length` automatically when you do not set it.
- `Client` only speaks plain `http://`; passing `https://` returns `HttpErr.UnsupportedScheme`.
- Always pair owning HTTP types (`Request`, `Response`, `Headers`, `MultipartBuilder`, and returned `String`/`Vec(u8)` values) with `defer ...deinit()`.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

1. Change the URL in `01_url_headers_and_messages.tnc` to `"http://example.com"` (no port and no path) and print `effective_port()` and `request_target()`.
2. Call `hdrs.set("x-tag", "final")` after the two `hdrs.add("X-Tag", ...)` calls and check how `hdrs.len()` changes.
3. Pass `"Bad Header\r\nEvil: 1"` to `hdrs.parse_header_line` and catch `HttpErr.InvalidHeader`.
4. Build a `404` response using `http.Response.init(http.STATUS_NOT_FOUND)`, format it with `.format_http1()`, and parse it back with `http.parse_response`. Verify `parsed.is_ok()` is `false`.
5. Decode a chunked body with three chunks: `"3\r\nfoo\r\n3\r\nbar\r\n3\r\nbaz\r\n0\r\n\r\n"`.
6. Try calling `http.post_json("https://example.com/api", "{\"a\":1}")` and print the error name when it fails with `UnsupportedScheme`.

</div>
</aside>

[Previous: Chapter 38](/chapters/38-networking-tcp-and-udp/) | [Next: Chapter 40](/chapters/40-concurrency-and-atomics/)
{% endraw %}
