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
  "Decisions with if and switch, loops, procedures, references, methods, and function pointers.",
)

#include "generated/06-decisions-if-and-switch.typ"
#include "generated/07-loops-while-loop-for.typ"
#include "generated/08-procedures-and-scope.typ"
#include "generated/09-value-vs-reference.typ"
#include "generated/10-methods-and-fn-pointers.typ"
