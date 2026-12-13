#import "template.typ": tinoc-book, part-page, note, pro-tip, watch-out, try-it

#show: tinoc-book.with(
  title: "The Tinoc Programming Book",
  subtitle: "A Hands-On Guide to Tinoc (beta-v1.0-p1)",
  author: "The Tinoc Contributors",
  version: "beta-v1.0-p1",
)

#part-page(
  "I",
  "Getting Started and Core Basics",
  "Setup, types, control flow, procedures, arrays, slices, and strings.",
)

#include "generated/01-welcome.typ"
#include "generated/02-variables-and-types.typ"
#include "generated/03-operators-and-control-flow.typ"
#include "generated/04-procedures-and-methods.typ"
#include "generated/05-arrays-slices-and-strings.typ"
