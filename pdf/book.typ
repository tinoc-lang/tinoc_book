#import "template.typ": tinoc-book, part-page, note, pro-tip, watch-out, try-it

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
)

#include "generated/11-fixed-arrays.typ"
#include "generated/12-slices-and-std-slice.typ"
#include "generated/13-strings-bytes-and-utf8.typ"
#include "generated/14-structs-and-data-layout.typ"
#include "generated/15-enums-unions-and-aliases.typ"

#part-page(
  "IV",
  "Pointers, Safety, and Error Handling",
  "References and raw pointers, multi-pointers and std.mem, Option($T), Err!T with try and catch, and defer/errdefer.",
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
)

#include "generated/26-modules-and-imports.typ"
#include "generated/27-packages-tncc-and-workspaces.typ"
#include "generated/28-files-os-time-and-terminal.typ"
#include "generated/29-testing-lsp-and-build-modes.typ"
#include "generated/30-c-interop-and-native-libs.typ"
