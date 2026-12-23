+++
title = "38. Networking: TCP and UDP"
description = "Work with IPv4 addresses, DNS resolution, TCP listeners and streams, timeouts, and UDP sockets using std.net."
weight = 38

[extra]
part = 8
part_label = "Part VIII · Networking, Data Formats, Concurrency & Advanced Tooling"
short_label = "38. Networking: TCP and UDP"
+++
{% raw %}
# Chapter 38: Networking: TCP and UDP

When two programs need to talk over a network or on the same machine, they use sockets. Tinoc gives you a clean POSIX socket wrapper in `std.net` with typed error handling, so you do not have to write raw C `sockaddr_in` boilerplate yourself.

Every `TcpListener`, `TcpStream`, and `UdpSocket` owns an OS file descriptor, so always pair creation with `defer s.close()`.

## Addresses, TCP, and UDP (`std.net`)

`std.net` re-exports three submodules (`addr`, `tcp`, and `udp`):

- **Errors (`NetErr`)**: `InvalidAddr`, `SocketFailed`, `BindFailed`, `ListenFailed`, `AcceptFailed`, `ConnectFailed`, `ReadFailed`, `WriteFailed`, `Closed`, `Timeout`, `ResolveFailed`, `SetOptFailed`.
- **IPv4 and socket addresses (`std.net.addr`)**:
  - `Ipv4Addr`: `Ipv4Addr.new(a, b, c, d)`, `Ipv4Addr.localhost()`, `Ipv4Addr.any()`, `Ipv4Addr.broadcast()`, `Ipv4Addr.parse(s)`, `Ipv4Addr.from_u32(v)`, `.to_u32()`, `.to_string()`, `.eq(other)`, `.is_loopback()`, `.is_unspecified()`, `.is_private()`.
  - `SocketAddrV4`: `SocketAddrV4.new(ip, port)`, `SocketAddrV4.localhost(port)`, `SocketAddrV4.any(port)`, `SocketAddrV4.parse(s)`, `.to_string()`, `.eq(other)`.
  - DNS and byte order: `resolve_ipv4(host, port)`, `htons`, `ntohs`, `htonl`, `ntohl`.
- **TCP (`std.net.tcp`)**:
  - `TcpListener`: `TcpListener.bind(host, port)`, `TcpListener.bind_addr(addr)`, `.local_addr()`, `.local_port()`, `.accept()`, `.accept_with_addr(): NetErr!TcpAccept`, `.close()`, `.is_open()`.
  - `TcpStream`: `TcpStream.connect(host, port)`, `TcpStream.connect_addr(addr)`, `.read(buf)`, `.read_exact(buf)`, `.read_all()`, `.write(data)`, `.write_all(data)`, `.write_str(text)`, `.set_read_timeout_ms(ms)`, `.set_write_timeout_ms(ms)`, `.set_nodelay(on)`, `.shutdown_write()`, `.shutdown_both()`, `.close()`, `.is_open()`.
- **UDP (`std.net.udp`)**:
  - `UdpSocket`: `UdpSocket.bind(host, port)`, `UdpSocket.bind_addr(addr)`, `.local_addr()`, `.local_port()`, `.send_to(data, dst)`, `.send_str_to(s, dst)`, `.recv_from(buf): NetErr!UdpRecv` (returns `{ n, peer }`), `.set_read_timeout_ms(ms)`, `.close()`, `.is_open()`.

## Loopback TCP Server and Client

Binding port `0` asks the OS to pick an unused ephemeral port. You can read the assigned port with `listener.local_port()`, which makes offline tests reliable because they never collide with an already-busy port.

**Listing 38.1: IPv4 addresses and loopback TCP (`code/ch38/01_addr_and_loopback_tcp.tnc`)**

```tinoc
import std {
    io;
    net : Ipv4Addr, SocketAddrV4, TcpListener, TcpStream, resolve_ipv4;
    collections.string : String;
}

proc main(): i32 {
    // 1. Parse and inspect IPv4 addresses
    let ip = Ipv4Addr.parse("127.0.0.1") catch -> e {
        io.printlnf("IP parse error: {}", @error_name(e));
        return 1;
    };
    let resolved = resolve_ipv4("localhost", 8080) catch -> e {
        io.printlnf("Resolve error: {}", @error_name(e));
        return 1;
    };
    mut addr_str: String = resolved.to_string();
    defer addr_str.deinit();
    io.printlnf("loopback={} resolved={}", ip.is_loopback(), addr_str.as_str());

    // 2. Bind an ephemeral loopback TCP listener on port 0
    mut listener = TcpListener.bind_addr(SocketAddrV4.localhost(0)) catch -> e {
        io.printlnf("Bind error: {}", @error_name(e));
        return 1;
    };
    defer listener.close();

    let port = listener.local_port() catch -> e {
        io.printlnf("Port error: {}", @error_name(e));
        return 1;
    };

    // 3. Connect a client on the same thread (kernel queues the handshake)
    mut client = TcpStream.connect_addr(SocketAddrV4.localhost(port)) catch -> e {
        io.printlnf("Connect error: {}", @error_name(e));
        return 1;
    };
    defer client.close();
    client.set_nodelay(true) catch {};
    client.set_read_timeout_ms(2000) catch {};

    mut server = listener.accept() catch -> e {
        io.printlnf("Accept error: {}", @error_name(e));
        return 1;
    };
    defer server.close();
    server.set_read_timeout_ms(2000) catch {};

    // 4. Send a message from client to server and reply back
    client.write_str("ping") catch -> e {
        io.printlnf("Client write error: {}", @error_name(e));
        return 1;
    };

    mut buf: [32]u8 = [0; 32];
    let n_req = server.read(buf[0..32]) catch -> e {
        io.printlnf("Server read error: {}", @error_name(e));
        return 1;
    };
    io.printlnf("server got='{}' ({} bytes)", @cast(str, buf[0..n_req]), n_req);

    server.write_str("pong") catch -> e {
        io.printlnf("Server write error: {}", @error_name(e));
        return 1;
    };
    server.shutdown_write() catch {};

    mut reply = client.read_all() catch -> e {
        io.printlnf("Client read_all error: {}", @error_name(e));
        return 1;
    };
    defer reply.deinit();
    io.printlnf("client got='{}' ({} bytes)", @cast(str, reply.as_slice()), reply.len());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch38/01_addr_and_loopback_tcp.tnc
  ╭─[ debug · builtin ]
  ├─ front   26.81 ms  lex · parse · sema · codegen
  ├─ cc       9.24 ms  <jit>
  ╰─ ok      36.05 ms
loopback=true resolved=127.0.0.1:8080
server got='ping' (4 bytes)
client got='pong' (4 bytes)
```

Notice `server.shutdown_write()`. Calling it sends a TCP `FIN` packet so `client.read_all()` knows the reply is done and returns immediately instead of waiting for a timeout.

## Sending and Receiving UDP Datagrams

UDP does not set up a connection. Each `send_to` or `send_str_to` sends one standalone packet, and `recv_from` gives you both the number of bytes received and the sender's `SocketAddrV4`.

**Listing 38.2: Sending and receiving UDP packets on loopback (`code/ch38/02_udp_loopback.tnc`)**

```tinoc
import std {
    io;
    net : SocketAddrV4, UdpSocket;
}

proc main(): i32 {
    mut receiver = UdpSocket.bind_addr(SocketAddrV4.localhost(0)) catch -> e {
        io.printlnf("Receiver bind error: {}", @error_name(e));
        return 1;
    };
    defer receiver.close();
    receiver.set_read_timeout_ms(2000) catch {};

    let recv_port = receiver.local_port() catch -> e {
        io.printlnf("Receiver port error: {}", @error_name(e));
        return 1;
    };

    mut sender = UdpSocket.bind_addr(SocketAddrV4.localhost(0)) catch -> e {
        io.printlnf("Sender bind error: {}", @error_name(e));
        return 1;
    };
    defer sender.close();

    let sent = sender.send_str_to("hello udp", SocketAddrV4.localhost(recv_port)) catch -> e {
        io.printlnf("UDP send error: {}", @error_name(e));
        return 1;
    };

    mut buf: [64]u8 = [0; 64];
    let pkt = receiver.recv_from(buf[0..64]) catch -> e {
        io.printlnf("UDP recv error: {}", @error_name(e));
        return 1;
    };

    io.printlnf("sent={} recv={} payload='{}' from_loopback={}",
        sent, pkt.n, @cast(str, buf[0..pkt.n]), pkt.peer.ip.is_loopback());
    return 0;
}
```

Exact terminal output:

```text
tinoc[RUN]: code/ch38/02_udp_loopback.tnc
  ╭─[ debug · builtin ]
  ├─ front   25.48 ms  lex · parse · sema · codegen
  ├─ cc       4.68 ms  <jit>
  ╰─ ok      30.15 ms
sent=9 recv=9 payload='hello udp' from_loopback=true
```

## Summary

- `std.net` provides `Ipv4Addr`, `SocketAddrV4`, `resolve_ipv4`, `TcpListener`, `TcpStream`, and `UdpSocket`.
- Always close sockets with `defer sock.close()`, and set timeouts with `set_read_timeout_ms` / `set_write_timeout_ms` so reads do not hang forever.
- Binding port `0` picks an ephemeral port that you can read back with `.local_port()`.
- Call `shutdown_write()` when a TCP peer finishes sending so the other side's `read_all()` sees EOF cleanly.

## Exercises

<aside class="callout callout-try-it">
<div class="callout-title"><svg class="icon" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg><span>Try It Yourself</span></div>
<div class="callout-body">

1. Parse `"192.168.1.5"` with `Ipv4Addr.parse` and print `.is_private()` and `.is_loopback()`.
2. Pass an invalid string like `"999.1.2.3"` to `Ipv4Addr.parse` and print `@error_name(e)`.
3. Update `01_addr_and_loopback_tcp.tnc` to use `listener.accept_with_addr()` and print the client's peer address.
4. Change `02_udp_loopback.tnc` so the receiver echoes the message back to `pkt.peer` and the sender reads the reply.
5. Set a `50` ms read timeout on a bound `UdpSocket` without sending anything, call `recv_from`, and catch `NetErr.Timeout`.

</div>
</aside>

[Previous: Chapter 37](/chapters/37-working-with-json/) | [Next: Chapter 39](/chapters/39-http-clients-and-messages/)
{% endraw %}
