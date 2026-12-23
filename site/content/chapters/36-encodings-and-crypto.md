+++
title = "36. Encodings and Crypto"
description = "Convert bytes with hex, Base64, and URL encoding, then hash data, sign messages with HMAC-SHA256, and read OS random bytes."
weight = 36

[extra]
part = 8
part_label = "Part VIII · Networking, Data Formats, Concurrency & Advanced Tooling"
short_label = "36. Encodings and Crypto"
+++
{% raw %}
# Chapter 36: Encodings and Crypto

Programs often need to turn raw bytes into safe text for URLs, headers, or logs. They also need to hash data, check message signatures, and generate random tokens. In Tinoc, `std.encoding` and `std.crypto` give you pure-Tinoc tools for both jobs, so you do not need external C libraries.

Every decoding and randomness call returns a typed error union, so you handle bad input and OS errors explicitly with `try` or `catch`.

## Encodings (`std.encoding`)

`std.encoding` re-exports three submodules and their error enums:

- **`std.encoding.hex`** (`HexErr`): `OddLength`, `InvalidChar`, `BufferTooSmall`.
  - Helpers: `encoded_len(n)`, `decoded_len(n): HexErr!usize`, `is_valid(s)`.
  - Encode: `encode(src, dst)`, `encode_upper(src, dst)`, `encode_to_string(src)`, `encode_upper_to_string(src)`, `encode_arena(&mut arena, src)`.
  - Decode: `decode(src, dst)`, `decode_to_vec(src)`. Accepts lowercase, uppercase, and mixed case.
- **`std.encoding.base64`** (`Base64Err`): `InvalidLength`, `InvalidChar`, `InvalidPadding`, `BufferTooSmall`.
  - Helpers: `encoded_len(n)`, `encoded_len_nopad(n)`, `max_decoded_len(n)`.
  - Encode: `encode(src, dst)`, `encode_url(src, dst)`, `encode_url_nopad(src, dst)`, `encode_to_string(src)`, `encode_url_to_string(src)`, `encode_url_nopad_to_string(src)`.
  - Decode: `decode(src, dst)`, `decode_url(src, dst)`, `decode_to_vec(src)`, `decode_url_to_vec(src)`. Decoding is strict: bad characters, wrong padding, and non-zero trailing pad bits are rejected.
- **`std.encoding.url`** (`UrlEncErr`): `InvalidEscape`, `BufferTooSmall`.
  - Helpers: `is_unreserved(b)`.
  - Component encoding (RFC 3986, spaces become `%20`): `encode_component(s)`, `encode_component_into(&mut dst, s)`, `decode(s)`.
  - Query encoding (spaces become `+`): `encode_query(s)`, `decode_query(s)`.

**Listing 36.1: Hex, Base64, and URL encoding with error handling (`code/ch36/01_hex_base64_url.tnc`)**

```tinoc
import std {
    io;
    collections.string : String;
    collections.vec : Vec;
    mem;
    encoding : hex, base64, url, HexErr, Base64Err, UrlEncErr;
}

proc check_invalid_inputs(): void {
    let bad_hex: HexErr!Vec(u8) = hex.decode_to_vec("abc");
    let _ = bad_hex catch -> e {
        io.printlnf("hex bad odd err={}", @error_name(e));
        let bad_b64: Base64Err!Vec(u8) = base64.decode_to_vec("a");
        let _ = bad_b64 catch -> be {
            io.printlnf("base64 bad err={}", @error_name(be));
            let bad_url: UrlEncErr!String = url.decode("%ZZ");
            let _ = bad_url catch -> ue {
                io.printlnf("url bad err={}", @error_name(ue));
                return;
            };
            return;
        };
        return;
    };
}

proc main(): i32 {
    mut arena: mem.Arena = mem.Arena.create(mem.kb(4));
    defer arena.destroy();

    // 1. Hex encoding and decoding
    let raw: [4]u8 = [0xCA, 0xFE, 0xBA, 0xBE];
    let hex_arena: str = hex.encode_arena(&mut arena, raw[0..4]);
    mut hex_upper: String = hex.encode_upper_to_string(raw[0..4]);
    defer hex_upper.deinit();

    mut decoded_hex: Vec(u8) = hex.decode_to_vec(hex_arena) catch -> e {
        io.printlnf("hex decode error: {}", @error_name(e));
        return 1;
    };
    defer decoded_hex.deinit();

    io.printlnf("hex lower={} upper={} valid={} len={}", hex_arena, hex_upper.as_str(), hex.is_valid(hex_arena), decoded_hex.len());

    // 2. Base64 standard and URL-safe unpadded
    let msg: str = "tinoc!";
    mut b64_std: String = base64.encode_to_string(msg.ptr[0..msg.len]);
    defer b64_std.deinit();
    mut b64_url: String = base64.encode_url_nopad_to_string(msg.ptr[0..msg.len]);
    defer b64_url.deinit();

    mut back_b64: Vec(u8) = base64.decode_url_to_vec(b64_url.as_str()) catch -> e {
        io.printlnf("base64 decode error: {}", @error_name(e));
        return 1;
    };
    defer back_b64.deinit();
    io.printlnf("base64 std={} url_nopad={} roundtrip={}", b64_std.as_str(), b64_url.as_str(), @cast(str, back_b64.as_slice()));

    // 3. URL component and query encoding
    mut comp: String = url.encode_component("hello world/a?b=1");
    defer comp.deinit();
    mut comp_dec: String = url.decode(comp.as_str()) catch -> e {
        io.printlnf("url decode error: {}", @error_name(e));
        return 1;
    };
    defer comp_dec.deinit();

    mut q: String = url.encode_query("a b+c");
    defer q.deinit();
    mut q_dec: String = url.decode_query(q.as_str()) catch -> e {
        io.printlnf("url query error: {}", @error_name(e));
        return 1;
    };
    defer q_dec.deinit();

    io.printlnf("url comp={} dec={}", comp.as_str(), comp_dec.as_str());
    io.printlnf("url query={} dec={}", q.as_str(), q_dec.as_str());

    // 4. Invalid inputs return typed errors
    check_invalid_inputs();
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch36/01_hex_base64_url.tnc
  ╭─[ debug · builtin ]
  ├─ front   30.39 ms  lex · parse · sema · codegen
  ├─ cc       4.81 ms  <jit>
  ╰─ ok      35.21 ms
hex lower=cafebabe upper=CAFEBABE valid=true len=4
base64 std=dGlub2Mh url_nopad=dGlub2Mh roundtrip=tinoc!
url comp=hello%20world%2Fa%3Fb%3D1 dec=hello world/a?b=1
url query=a+b%2Bc dec=a b+c
hex bad odd err=OddLength
base64 bad err=InvalidLength
url bad err=InvalidEscape
```

## Crypto (`std.crypto`)

`std.crypto` re-exports four submodules, plus `CryptoErr`, `ct_eq`, and `fill_bytes`:

- **`std.crypto.sha256`**: constants `DIGEST_LEN` (32) and `BLOCK_LEN` (64).
  - Streaming: `Sha256.init()`, `.update(data)`, `.update_str(data)`, `.final(): [32]u8`. Do not call `.update()` after `.final()`.
  - One-shot: `hash(data)`, `hash_str(s)`, `digest_to_hex(d)`, `hash_hex(data)`, `hash_str_hex(s)`.
- **`std.crypto.sha1`**: constants `DIGEST_LEN` (20) and `BLOCK_LEN` (64).
  - Same shape as SHA-256 (`Sha1.init()`, `.update`, `.update_str`, `.final(): [20]u8`, `hash`, `hash_str`, `digest_to_hex`, `hash_hex`, `hash_str_hex`).
  - Only use SHA-1 for older protocols like WebSocket `Sec-WebSocket-Accept` (RFC 6455) or Git object IDs, because it is no longer safe for new security work.
- **`std.crypto.hmac`**: HMAC-SHA256 (RFC 2104 / RFC 4231). Keys longer than 64 bytes are hashed first.
  - Streaming: `HmacSha256.init(key)`, `HmacSha256.init_str(key)`, `.update(data)`, `.update_str(s)`, `.final(): [32]u8`.
  - One-shot: `sha256(key, msg)`, `sha256_str(key, msg)`, `sha256_hex(key, msg)`, `verify_sha256(key, msg, expected): bool`.
- **`std.crypto.random`** (`CryptoErr`: `EntropyUnavailable`): reads OS entropy from `/dev/urandom` and retries on `EINTR`.
  - Random values: `fill_bytes(dst: []mut u8): CryptoErr!void`, `random_u32()`, `random_u64()`, `random_hex(num_bytes)`.
  - Constant-time checks: `ct_eq(a, b)`, `ct_eq_32(a, b)`, `ct_eq_str(a, b)`. Use these when comparing secrets, tags, or tokens so timing does not leak where two values differ.

**Listing 36.2: SHA-256, SHA-1, HMAC-SHA256, and OS randomness (`code/ch36/02_sha256_hmac_random.tnc`)**

```tinoc
import std {
    io;
    collections.string : String;
    crypto : sha256, sha1, hmac, random, CryptoErr, ct_eq, fill_bytes;
}

proc main(): i32 {
    // 1. One-shot and streaming SHA-256
    let msg: str = "tinoc-crypto";
    mut d_hex: String = sha256.hash_str_hex(msg);
    defer d_hex.deinit();

    mut hasher: sha256.Sha256 = sha256.Sha256.init();
    hasher.update_str("tinoc-");
    hasher.update_str("crypto");
    let streamed: [32]u8 = hasher.final();
    let oneshot: [32]u8 = sha256.hash_str(msg);

    io.printlnf("sha256={}", d_hex.as_str());
    io.printlnf("streaming matches={}", ct_eq(streamed[0..32], oneshot[0..32]));

    // 2. SHA-1 (for legacy protocols only, not new security work)
    mut s1_hex: String = sha1.hash_str_hex("abc");
    defer s1_hex.deinit();
    io.printlnf("sha1(abc)={}", s1_hex.as_str());

    // 3. HMAC-SHA256 signing and constant-time verification
    let key: str = "my-secret-key";
    let payload: str = "user=prathmesh&role=admin";
    let tag: [32]u8 = hmac.sha256_str(key, payload);
    mut tag_hex: String = sha256.digest_to_hex(tag);
    defer tag_hex.deinit();

    let ok_valid: bool = hmac.verify_sha256(key.ptr[0..key.len], payload.ptr[0..payload.len], tag);
    let tampered: str = "user=prathmesh&role=guest";
    let ok_tampered: bool = hmac.verify_sha256(key.ptr[0..key.len], tampered.ptr[0..tampered.len], tag);

    io.printlnf("hmac={}", tag_hex.as_str());
    io.printlnf("hmac ok={} tampered_ok={}", ok_valid, ok_tampered);

    // 4. OS randomness and constant-time string comparison
    mut nonce: String = random.random_hex(16) catch -> e {
        io.printlnf("random error: {}", @error_name(e));
        return 1;
    };
    defer nonce.deinit();

    mut rbuf: [16]u8 = [0; 16];
    let fill_res: CryptoErr!void = fill_bytes(rbuf[0..16]);
    fill_res catch -> e {
        io.printlnf("fill_bytes error: {}", @error_name(e));
        return 1;
    };

    let same: bool = random.ct_eq_str(nonce.as_str(), nonce.as_str());
    io.printlnf("nonce hex len={} ct_eq_self={}", nonce.len(), same);
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch36/02_sha256_hmac_random.tnc
  ╭─[ debug · builtin ]
  ├─ front   24.13 ms  lex · parse · sema · codegen
  ├─ cc       5.16 ms  <jit>
  ╰─ ok      29.29 ms
sha256=40076f564a47aefaf5e14ee65c2c04c8090d8affbbcb2fa012bcfa0d654b18a1
streaming matches=true
sha1(abc)=a9993e364706816aba3e25717850c26c9cd0d89d
hmac=1818a53acf96c6e6cb2d8398ccf8af948afe49dd967b07062b14ac6e036c9192
hmac ok=true tampered_ok=false
nonce hex len=32 ct_eq_self=true
```

## Summary

- `std.encoding` covers `hex`, `base64`, and `url` with strict decoding and typed errors (`HexErr`, `Base64Err`, `UrlEncErr`).
- Use `base64.encode_url_nopad_to_string` for URL-safe tokens that do not need percent-encoding.
- Use `std.crypto.sha256` and `std.crypto.hmac` for hashes and message signatures, and keep `sha1` only for older protocols.
- Always compare tags and tokens in constant time with `hmac.verify_sha256`, `ct_eq`, `ct_eq_32`, or `ct_eq_str`.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

1. Encode `"hello world"` with `base64.encode_to_string`, decode it back with `base64.decode_to_vec`, and check that the bytes match.
2. Write a short helper that takes a `str`, checks `hex.is_valid`, and prints `HexErr.InvalidChar` if you pass `"zz"`.
3. Encode a query value that contains spaces and `+` with `url.encode_query`, and check that `url.decode_query` gives back the original text.
4. Hash the same message in three chunks with `sha256.Sha256` and verify the digest matches `sha256.hash_str` using `ct_eq_32`.
5. Generate two random nonces with `random.random_hex(16)` and check with `random.ct_eq_str` that they are not equal.

</div>
</aside>

[Previous: Chapter 35](/chapters/35-tinoc-roadmap/) | [Next: Chapter 37](/chapters/37-working-with-json/)
{% endraw %}
