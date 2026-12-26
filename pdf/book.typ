#import "template.typ": tinoc-book, part-page, colophon-page, code-box, terminal-box, note, pro-tip, watch-out, try-it

#show: tinoc-book.with(
  title: "The Tinoc Programming Book",
  subtitle: "A Hands-On Guide to Tinoc (beta-v1.0-p1)",
  author: "The Tinoc Contributors",
  version: "beta-v1.0-p1",
)

#part-page(
  "I",
  "Getting Started and First Programs",
  "Setup with builtin libtcc, bytes and types, variables, operators, comments, and console I/O.",
  chapters: (
    link(<ch-01>)[1. Welcome to Tinoc],
    link(<ch-02>)[2. Bytes, Memory, and Primitive Types],
    link(<ch-03>)[3. Variables, Constants, and Casting],
    link(<ch-04>)[4. Operators and Expressions],
    link(<ch-05>)[5. Comments, Formatting, and Console I/O],
  ),
)

#include "generated/01-welcome.typ"
#include "generated/02-bytes-memory-and-types.typ"
#include "generated/03-variables-constants-and-casting.typ"
#include "generated/04-operators-and-expressions.typ"
#include "generated/05-comments-formatting-and-io.typ"

#part-page(
  "II",
  "Control Flow and Procedures",
  "Decisions with if and switch, loops, procedures, references, associated and receiver procedures, and function pointers.",
  chapters: (
    link(<ch-06>)[6. Decisions: if and switch],
    link(<ch-07>)[7. Loops: while, loop, and for],
    link(<ch-08>)[8. Procedures and Scope],
    link(<ch-09>)[9. Value vs. Reference],
    link(<ch-10>)[10. Methods and Function Pointers],
  ),
)

#include "generated/06-decisions-if-and-switch.typ"
#include "generated/07-loops-while-loop-for.typ"
#include "generated/08-procedures-and-scope.typ"
#include "generated/09-value-vs-reference.typ"
#include "generated/10-methods-and-fn-pointers.typ"

#part-page(
  "III",
  "Compound Data and Text",
  "Fixed arrays, slices and std.slice, strings and UTF-8, structs and memory layout, enums, unions, and type aliases.",
  chapters: (
    link(<ch-11>)[11. Fixed-Size Arrays],
    link(<ch-12>)[12. Slices and std.slice],
    link(<ch-13>)[13. Strings, Bytes, and UTF-8],
    link(<ch-14>)[14. Structs and Data Layout],
    link(<ch-15>)[15. Enums, Unions, and Type Aliases],
  ),
)

#include "generated/11-fixed-arrays.typ"
#include "generated/12-slices-and-std-slice.typ"
#include "generated/13-strings-bytes-and-utf8.typ"
#include "generated/14-structs-and-data-layout.typ"
#include "generated/15-enums-unions-and-aliases.typ"

#part-page(
  "IV",
  "Pointers, Safety, and Error Handling",
  "References and raw pointers, multi-pointers and std.mem, Option(T), Err!T with try and catch, and defer/errdefer.",
  chapters: (
    link(<ch-16>)[16. References and Raw Pointers],
    link(<ch-17>)[17. Multi-Pointers and Memory Ops],
    link(<ch-18>)[18. Missing Values: Option(T)],
    link(<ch-19>)[19. Error Unions: try and catch],
    link(<ch-20>)[20. Cleanup with defer and errdefer],
  ),
)

#include "generated/16-references-and-raw-pointers.typ"
#include "generated/17-multi-pointers-and-memory-ops.typ"
#include "generated/18-option-missing-values.typ"
#include "generated/19-error-unions-try-and-catch.typ"
#include "generated/20-cleanup-defer-and-errdefer.typ"

#part-page(
  "V",
  "Generics, Compile-Time Code, and Allocators",
  "Generic procs and types, when/where and reflection, Allocator, Arena/FixedBuffer/Pool/Tracking, and std.collections.",
  chapters: (
    link(<ch-21>)[21. Generic Procedures and Types],
    link(<ch-22>)[22. Comptime, Variadics, and Reflection],
    link(<ch-23>)[23. Stack, Heap, and Allocators],
    link(<ch-24>)[24. Arenas, Buffers, Pools, and Tracking],
    link(<ch-25>)[25. Standard Collections],
  ),
)

#include "generated/21-generic-procedures-and-types.typ"
#include "generated/22-comptime-variadics-reflection.typ"
#include "generated/23-stack-heap-and-allocators.typ"
#include "generated/24-arenas-buffers-pools-tracking.typ"
#include "generated/25-standard-collections.typ"

#part-page(
  "VI",
  "Projects, Standard Library, Tooling, and C Interop",
  "Modules and visibility, tinoc.tncc and workspaces, std.fs/os/time/math/term, testing and LSP, and C interop.",
  chapters: (
    link(<ch-26>)[26. Modules and Imports],
    link(<ch-27>)[27. Packages, tinoc.tncc, and Workspaces],
    link(<ch-28>)[28. Files, OS, Time, and Terminal],
    link(<ch-29>)[29. Testing, LSP, and Build Modes],
    link(<ch-30>)[30. C Interop and Native Libraries],
  ),
)

#include "generated/26-modules-and-imports.typ"
#include "generated/27-packages-tncc-and-workspaces.typ"
#include "generated/28-files-os-time-and-terminal.typ"
#include "generated/29-testing-lsp-and-build-modes.typ"
#include "generated/30-c-interop-and-native-libs.typ"

#part-page(
  "VII",
  "Real Projects and the Tinoc Roadmap",
  "CLI Task Manager, Fast Text and Log Analyzer, Capstone Project (engine, zero-leak tests, shipping), and the p1/p2 (PP) and planned p3 (DDPP) Roadmap.",
  chapters: (
    link(<ch-31>)[31. Mini-Project 1: CLI Task Manager],
    link(<ch-32>)[32. Mini-Project 2: Log Analyzer],
    link(<ch-33>)[33. Capstone Part 1],
    link(<ch-34>)[34. Capstone Part 2],
    link(<ch-35>)[35. The Tinoc Roadmap],
  ),
)

#include "generated/31-project-cli-task-manager.typ"
#include "generated/32-project-log-analyzer.typ"
#include "generated/33-capstone-part-1.typ"
#include "generated/34-capstone-part-2.typ"
#include "generated/35-tinoc-roadmap.typ"

#part-page(
  "VIII",
  "Networking, Data Formats, Concurrency, and Advanced Tooling",
  "std.encoding and std.crypto, std.json, std.net (TCP/UDP), std.http, std.sync, std.log, build.tnc and workspaces, and cross-compilation sysroots.",
  chapters: (
    link(<ch-36>)[36. Encodings and Crypto],
    link(<ch-37>)[37. Working with JSON],
    link(<ch-38>)[38. Networking: TCP and UDP],
    link(<ch-39>)[39. HTTP Clients and Messages],
    link(<ch-40>)[40. Concurrency and Atomics],
    link(<ch-41>)[41. Structured Logging],
    link(<ch-42>)[42. Build Scripts, Caching, and Workspaces],
    link(<ch-43>)[43. Cross-Compilation and Sysroots],
  ),
)

#include "generated/36-encodings-and-crypto.typ"
#include "generated/37-working-with-json.typ"
#include "generated/38-networking-tcp-and-udp.typ"
#include "generated/39-http-clients-and-messages.typ"
#include "generated/40-concurrency-and-atomics.typ"
#include "generated/41-structured-logging.typ"
#include "generated/42-build-scripts-caching-and-workspaces.typ"
#include "generated/43-cross-compilation-and-sysroots.typ"

#part-page(
  "Appendices",
  "Complete Tinoc Reference",
  "Language reference (keywords, operators, 39 @ builtins, 6 # tags), Standard Library index, CLI & tinoc.tncc reference, and C/C++/Go/Rust migration guide.",
  chapters: (
    link(<app-a>)[Appendix A: Language Reference],
    link(<app-b>)[Appendix B: Standard Library Reference],
    link(<app-c>)[Appendix C: CLI & tinoc.tncc Reference],
    link(<app-d>)[Appendix D: Coming from C, C++, Go, or Rust],
  ),
)

#include "generated/appendix-a-language-reference.typ"
#include "generated/appendix-b-stdlib-reference.typ"
#include "generated/appendix-c-cli-and-tncc-reference.typ"
#include "generated/appendix-d-coming-from-other-languages.typ"

#colophon-page(version: "beta-v1.0-p1")
