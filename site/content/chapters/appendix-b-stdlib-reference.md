+++
title = "Appendix B: Standard Library Reference"
description = "Complete index of every std module, collection, allocator, and error enum in Tinoc beta-v1.0-p1."
weight = 102

[extra]
part = 9
part_label = "Appendices · Complete Tinoc Reference"
short_label = "Appendix B: Standard Library Reference"
+++
{% raw %}
# Appendix B: Standard Library Reference

Every module below ships in `std/` with Tinoc **`beta-v1.0-p1`** (`std.STD_VERSION == "beta-v1.0-p1"`). Import individual modules (`import std.io;`), grouped modules (`import std { io; fs; mem; }`), or selective symbols (`import std.collections : Vec, HashMap;`).

## Module Index

| Module | Purpose | Key Types & Procedures |
| :--- | :--- | :--- |
| `std.io` | Console and file-descriptor I/O | `STDIN_FD`, `STDOUT_FD`, `STDERR_FD`, `print`/`println`, `printf`/`printlnf`, `eprint`/`eprintln`/`eprintlnf`, `fprint`/`fprintf`/`fprintlnf`, `read_line`, `read_all`, `read_some`, `write_all`, `write_str`, `flush` |
| `std.fmt` | String formatting & padding | `format`, `format_arena`, `formatf_into`, `format_into`, `format_many_into`, `format_joined_into`, `to_string`, `to_str`, `format_hex`, `format_bin`, `format_oct`, `format_f64_prec`, `format_pad_left`, `format_pad_right` |
| `std.string` | Zero-copy `str` inspection, splitting & parsing | `eq`, `cmp`, `eq_ignore_ascii_case`, `starts_with`, `ends_with`, `strip_prefix`, `strip_suffix`, `contains`, `index_of`, `last_index_of`, `count`, `trim`/`trim_start`/`trim_end`, `lines`, `split`, `split_byte`, `parse_u64`, `parse_i64`, `parse_i64_radix`, `parse_f64`, `parse_bool`, `from_cstr`, `concat`, `join`, `to_upper_ascii`, `to_lower_ascii` |
| `std.utf8` | UTF-8 decoding, encoding & ASCII classifiers | `DecodedChar`, `CodepointIter`, `decode_first`, `encode`, `char_len`, `is_valid`, `codepoint_count`, `is_ascii`, `is_alpha`, `is_digit`, `is_alnum`, `is_hex`, `is_space`, `is_upper`, `is_lower`, `to_upper_ascii`, `to_lower_ascii`, `hex_val` |
| `std.slice` | Generic slice algorithms | `eq`, `fill`, `copy`, `swap_at`, `reverse`, `rotate_left`, `index_of`, `last_index_of`, `contains`, `count`, `starts_with`, `ends_with`, `is_sorted`, `sort`, `sort_by`, `binary_search`, `min_val`, `max_val`, `sum`, `dedup` |
| `std.option` | Nullable-free optional values | `Option($T)` with `.some(v)`, `.none()`, `.from_ptr(p)`, `.is_some()`, `.is_none()`, `.unwrap()`, `.unwrap_or(d)`, `.or_else(...)`, `.and_then(...)`, `.map(...)`, `.filter(...)`, `.replace(...)`, `.take()`, `.clear()`, `.eq(...)` |
| `std.mem` | Low-level memory ops & allocators | `Allocator`, `heap_allocator()`, `Arena` (`create`, `try_create`, `from_buf`, `temp`, `reset`, `destroy`, `used`, `remaining`), `FixedBufferAllocator`, `PoolAllocator`, `TrackingAllocator` (`has_leaks`, `leaked_bytes`, `leaked_count`), `kb`/`mb`/`gb`, `align_up`/`align_down`, `copy`, `move_bytes`, `zero`, `set`, `eql`, `swap` |
| `std.collections` | Re-exported dynamic data structures | `Vec($T)`, `String`, `HashMap($K, $V)`, `HashSet($T)`, `Deque($T)`, `BitSet`, `StrPool` |
| `std.fs` | Filesystem and streaming files | `File` (`open_read`, `create`, `open_append`, `read`, `write`, `write_str`, `flush`, `size`, `close`), `read_file`, `read_to_string`, `read_bytes`, `write_file`, `write_bytes`, `append_file`, `exists`, `is_file`, `is_dir`, `file_size`, `remove`, `rename`, `copy_file`, `mkdir`, `rmdir` |
| `std.path` | Cross-platform path manipulation | `SEP`, `is_abs`, `is_rel`, `dirname`, `basename`, `extension`, `stem`, `has_ext`, `split_ext`, `join`, `join_many`, `with_ext`, `normalize` |
| `std.os` | Environment, process & CLI args | `args(argc, argv)`, `env`, `env_or`, `has_env`, `set_env`, `unset_env`, `cwd`, `chdir`, `temp_dir`, `pid`, `exit`, `abort`, `run`, `run_capture` (`CmdResult`) |
| `std.time` | Monotonic clocks, durations & wall time | `Duration` (`from_ns`/`us`/`ms`/`secs`, `as_ns`/`us`/`ms`/`secs`/`secs_f64`, `add`, `sub`, `mul`), `Instant` (`now`, `elapsed`, `duration_since`), `Stopwatch` (`start_new`, `pause`, `resume`, `reset`, `elapsed`), `unix_secs`, `unix_ms`, `unix_ns`, `sleep_ms` |
| `std.math` | Constants, trigonometry, checked & bit math | `PI`, `TAU`, `E`, `SQRT2`, `I8_MIN`..`U64_MAX`, `Numeric($T)`, `min`, `max`, `clamp`, `abs`, `sqrt`, `pow`, `sin`, `cos`, `tan`, `atan2`, `floor`, `ceil`, `round`, `trunc`, `add_checked_i64`, `div_checked_i64`, `gcd`, `next_pow2`, `popcount_u64` |
| `std.hash` | Non-cryptographic hashing | `FNV_OFFSET_BASIS`, `FNV_PRIME`, `Hasher` (`init`, `with_seed`, `write_u8`, `write_u64`, `write_bytes`, `write_str`, `finish`), `fnv1a_bytes`, `fnv1a_str`, `splitmix64`, `combine`, `hash_value`, `key_eq` |
| `std.rand` | Deterministic PRNG | `Rng` (`Rng.seed(u64)`, `next_u64`, `next_u32`, `next_bool`, `next_f64`, `range_u64`, `range_i64`, `fill_bytes`, `shuffle`) |
| `std.term` | ANSI colors, styles & TTY detection | `RESET`, `BOLD`, `DIM`, `ITALIC`, `UNDERLINE`, `RED`..`WHITE`, `BRIGHT_*`, `BG_*`, `is_tty(fd)`, `term_size()` |
| `std.testing` | Unit test assertions for `#test` | `expect`, `expect_true`, `expect_false`, `expect_eq`, `expect_ne`, `expect_lt`/`le`/`gt`/`ge`, `expect_approx`, `expect_str_eq`/`ne`/`contains`/`starts_with`/`ends_with`, `expect_slice_eq`, `expect_null`/`not_null`, `expect_some`, `expect_none` |
| `std.encoding` | Hex, Base64, and URL percent/query encoding | `hex` (`encode*`, `decode*`, `is_valid`), `base64` (`encode*`, `decode*`, URL-safe/nopad), `url` (`encode_component`, `decode`, `encode_query`, `decode_query`) |
| `std.crypto` | Hashing, HMAC-SHA256, and OS randomness | `sha256` (`Sha256`, `hash*`), `sha1` (`Sha1`, `hash*`), `hmac` (`HmacSha256`, `sha256*`, `verify_sha256`), `random` (`fill_bytes`, `random_u32`/`u64`/`hex`, `ct_eq*`) |
| `std.json` | Arena-backed JSON parser, writer, and encoder | `JsonValue`, `JsonKind`, `parse`, `parse_with_depth`, `stringify`, `stringify_pretty`, `JsonWriter`, reflection `encode` / `encode_into` |
| `std.net` | IPv4 addresses, DNS, TCP, and UDP sockets | `Ipv4Addr`, `SocketAddrV4`, `resolve_ipv4`, `TcpListener`, `TcpStream`, `TcpAccept`, `UdpSocket`, `UdpRecv`, `htons`/`ntohs`/`htonl`/`ntohl` |
| `std.http` | HTTP/1.1 URLs, headers, messages, and client | `Url`, `Headers`, `Method`, `Request`, `Response`, `MultipartBuilder`, `parse_request`, `parse_response`, `decode_chunked`, `Client`, `get`, `post_json` |
| `std.sync` | POSIX threads, locks, and atomics | `Mutex`, `CondVar`, `Once`, `WaitGroup`, `Thread`, `AtomicI64`, `AtomicBool` (auto-links `-lpthread`) |
| `std.log` | Level-filtered structured logging | `Level`, `Logger` (`stderr_logger`, `stdout_logger`, `fd_logger`, `with_*`, `format_entry`), global `set_*`, `trace`/`debug`/`info`/`warn`/`err` and `*f` variants |

## `std.collections` Quick Matrix

| Collection | Constructors | Custom Allocator? | Cleanup |
| :--- | :--- | :--- | :--- |
| `Vec($T)` | `init()`, `with_capacity(n)`, `init_in(a)`, `with_capacity_in(a, n)` | Yes | `defer v.deinit();` |
| `String` | `init()`, `with_capacity(n)`, `from_str(s)`, `*_in(a, ...)` | Yes | `defer s.deinit();` |
| `HashMap($K, $V)` | `init()`, `with_capacity(n)` | Uses heap | `defer m.deinit();` |
| `HashSet($T)` | `init()`, `with_capacity(n)` | Uses heap | `defer s.deinit();` |
| `Deque($T)` | `init()`, `with_capacity(n)` | Uses heap | `defer d.deinit();` |
| `BitSet` | `init()`, `with_bits(n)` | Uses heap | `defer b.deinit();` |
| `StrPool` | `init()`, `with_arena_bytes(n)` | Internal arena | `defer p.deinit();` |

## Standard Library Error Enums (15)

Every fallible `std` procedure returns one of these seven `error` enums:

| Enum | Module | Variants |
| :--- | :--- | :--- |
| `FsErr` | `std.fs` | `OpenFailed`, `ReadFailed`, `WriteFailed`, `SeekFailed`, `RemoveFailed`, `RenameFailed`, `MkdirFailed`, `RmdirFailed`, `StatFailed`, `Closed` |
| `IoErr` | `std.io` | `ReadFailed`, `WriteFailed`, `InvalidFd` |
| `MathErr` | `std.math` | `Overflow`, `Underflow`, `DivisionByZero` |
| `MemErr` | `std.mem` | `OutOfMemory`, `InvalidAlign`, `Overflow`, `BufferTooSmall` |
| `OsErr` | `std.os` | `EnvFailed`, `GetCwdFailed`, `ChdirFailed`, `SpawnFailed` |
| `ParseErr` | `std.string` | `Empty`, `InvalidDigit`, `Overflow` |
| `Utf8Err` | `std.utf8` | `Empty`, `InvalidByte`, `Truncated`, `Overlong`, `InvalidCodepoint`, `BufferTooSmall` |
| `Base64Err` | `std.encoding.base64` | `InvalidLength`, `InvalidChar`, `InvalidPadding`, `BufferTooSmall` |
| `HexErr` | `std.encoding.hex` | `OddLength`, `InvalidChar`, `BufferTooSmall` |
| `UrlEncErr` | `std.encoding.url` | `InvalidEscape`, `BufferTooSmall` |
| `CryptoErr` | `std.crypto.random` | `EntropyUnavailable` |
| `JsonErr` | `std.json` | `UnexpectedEof`, `UnexpectedToken`, `InvalidEscape`, `InvalidUnicode`, `InvalidNumber`, `MaxDepthExceeded`, `TrailingTokens`, `OutOfMemory` |
| `NetErr` | `std.net` | `InvalidAddr`, `SocketFailed`, `BindFailed`, `ListenFailed`, `AcceptFailed`, `ConnectFailed`, `ReadFailed`, `WriteFailed`, `Closed`, `Timeout`, `ResolveFailed`, `SetOptFailed` |
| `HttpErr` | `std.http` | `InvalidUrl`, `InvalidMethod`, `InvalidStatus`, `InvalidHeader`, `InvalidRequest`, `InvalidResponse`, `InvalidChunk`, `UnsupportedScheme`, `BodyTooLarge`, `ConnectionFailed`, `IoFailed` |
| `SyncErr` | `std.sync` | `InitFailed`, `LockFailed`, `Busy`, `Timeout`, `SpawnFailed`, `JoinFailed`, `OutOfMemory` |
{% endraw %}
