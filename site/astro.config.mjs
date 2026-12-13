import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const tinocGrammarPath = path.resolve(__dirname, '../grammars/tinoc.tmLanguage.json');
const tinocGrammar = JSON.parse(fs.readFileSync(tinocGrammarPath, 'utf-8'));

export default defineConfig({
  integrations: [
    starlight({
      title: 'The Tinoc Book',
      description: 'A hands-on guide to the Tinoc programming language (beta-v1.0-p1).',
      customCss: ['./src/styles/custom.css'],
      head: [
        {
          tag: 'link',
          attrs: { rel: 'preconnect', href: 'https://fonts.googleapis.com' },
        },
        {
          tag: 'link',
          attrs: { rel: 'preconnect', href: 'https://fonts.gstatic.com', crossorigin: true },
        },
        {
          tag: 'link',
          attrs: {
            rel: 'stylesheet',
            href: 'https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wght@12..96,500..800&family=Cascadia+Code:ital,wght@0,400..700;1,400..700&family=Newsreader:ital,opsz,wght@0,6..72,400..700;1,6..72,400..700&display=swap',
          },
        },
      ],
      expressiveCode: {
        themes: ['github-light', 'github-dark'],
        styleOverrides: {
          codeFontFamily: "'Cascadia Code', ui-monospace, SFMono-Regular, Menlo, monospace",
          codeFontSize: '0.88rem',
          borderRadius: '0.45rem',
        },
        shiki: {
          langs: [
            {
              ...tinocGrammar,
              id: 'tinoc',
              aliases: ['tnc'],
            },
          ],
        },
      },
      sidebar: [
        {
          label: 'Part I: Getting Started & First Programs',
          items: [
            { label: '1. Welcome to Tinoc', slug: 'chapters/01-welcome' },
            { label: '2. Bytes, Memory, and Primitive Types', slug: 'chapters/02-bytes-memory-and-types' },
            { label: '3. Variables, Constants, and Casting', slug: 'chapters/03-variables-constants-and-casting' },
            { label: '4. Operators and Expressions', slug: 'chapters/04-operators-and-expressions' },
            { label: '5. Comments, Formatting, and Console I/O', slug: 'chapters/05-comments-formatting-and-io' },
          ],
        },
        {
          label: 'Part II: Control Flow & Procedures',
          collapsed: true,
          items: [
            { label: '6. Decisions: if, else, and switch', slug: 'chapters/06-decisions-if-and-switch' },
            { label: '7. Loops: while, loop, and for', slug: 'chapters/07-loops-while-loop-for' },
            { label: '8. Procedures and Scope', slug: 'chapters/08-procedures-and-scope' },
            { label: '9. Value vs. Reference', slug: 'chapters/09-value-vs-reference' },
            { label: '10. Methods and Function Pointers', slug: 'chapters/10-methods-and-fn-pointers' },
          ],
        },
        {
          label: 'Part III: Compound Data & Text',
          collapsed: true,
          items: [
            { label: '11. Fixed Arrays', slug: 'chapters/11-fixed-arrays' },
            { label: '12. Slices and std.slice', slug: 'chapters/12-slices-and-std-slice' },
            { label: '13. Strings, Bytes, and UTF-8', slug: 'chapters/13-strings-bytes-and-utf8' },
            { label: '14. Structs and Data Layout', slug: 'chapters/14-structs-and-data-layout' },
            { label: '15. Enums, Unions, and Aliases', slug: 'chapters/15-enums-unions-and-aliases' },
          ],
        },
        {
          label: 'Part IV: Pointers, Safety & Errors',
          collapsed: true,
          items: [
            { label: '16. References and Raw Pointers', slug: 'chapters/16-references-and-raw-pointers' },
            { label: '17. Multi-Pointers and Memory Ops', slug: 'chapters/17-multi-pointers-and-memory-ops' },
            { label: '18. Missing Values: Option($T)', slug: 'chapters/18-option-missing-values' },
            { label: '19. Error Unions: Err!T, try, catch', slug: 'chapters/19-error-unions-try-and-catch' },
            { label: '20. Cleanup: defer and errdefer', slug: 'chapters/20-cleanup-defer-and-errdefer' },
          ],
        },
        {
          label: 'Part V: Generics & Explicit Allocators',
          collapsed: true,
          items: [
            { label: '21. Generic Procedures and Types', slug: 'chapters/21-generic-procedures-and-types' },
            { label: '22. Comptime, Variadics & Reflection', slug: 'chapters/22-comptime-variadics-reflection' },
            { label: '23. Stack, Heap, and Allocator', slug: 'chapters/23-stack-heap-and-allocators' },
            { label: '24. Arenas, Pools & Leak Tracking', slug: 'chapters/24-arenas-buffers-pools-tracking' },
            { label: '25. Standard Collections', slug: 'chapters/25-standard-collections' },
          ],
        },
        {
          label: 'Part VI: Projects, Stdlib & C Interop',
          collapsed: true,
          items: [
            { label: '26. Modules, Visibility, and Imports', slug: 'chapters/26-modules-and-imports' },
            { label: '27. Packages, tinoc.tncc & Workspaces', slug: 'chapters/27-packages-tncc-and-workspaces' },
            { label: '28. Files, OS, Time, Math & Terminal', slug: 'chapters/28-files-os-time-and-terminal' },
            { label: '29. Testing, LSP, and Build Modes', slug: 'chapters/29-testing-lsp-and-build-modes' },
            { label: '30. C Interop and Native Libraries', slug: 'chapters/30-c-interop-and-native-libs' },
          ],
        },
        {
          label: 'Part VII: Real Projects & Roadmap',
          collapsed: true,
          items: [
            { label: '31. Mini-Project 1: CLI Task Manager', slug: 'chapters/31-project-cli-task-manager' },
            { label: '32. Mini-Project 2: Log Analyzer', slug: 'chapters/32-project-log-analyzer' },
            { label: '33. Capstone (Part 1): Core Engine', slug: 'chapters/33-capstone-part-1' },
            { label: '34. Capstone (Part 2): Test & Ship', slug: 'chapters/34-capstone-part-2' },
            { label: '35. The Tinoc Roadmap (p1, p2, p3)', slug: 'chapters/35-tinoc-roadmap' },
          ],
        },
        {
          label: 'Appendices (Complete Reference)',
          collapsed: true,
          items: [
            { label: 'Appendix A: Language Reference', slug: 'chapters/appendix-a-language-reference' },
            { label: 'Appendix B: Stdlib Reference', slug: 'chapters/appendix-b-stdlib-reference' },
            { label: 'Appendix C: CLI & tinoc.tncc Reference', slug: 'chapters/appendix-c-cli-and-tncc-reference' },
            { label: 'Appendix D: Coming from C/C++/Go/Rust', slug: 'chapters/appendix-d-coming-from-other-languages' },
          ],
        },
      ],
    }),
  ],
});
