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
          label: 'Part I: Getting Started & Basics',
          items: [
            { label: '1. Welcome to Tinoc', slug: 'chapters/01-welcome' },
            { label: '2. Variables, Constants, and Types', slug: 'chapters/02-variables-and-types' },
            { label: '3. Operators and Control Flow', slug: 'chapters/03-operators-and-control-flow' },
            { label: '4. Procedures and Methods', slug: 'chapters/04-procedures-and-methods' },
            { label: '5. Arrays, Slices, and Strings', slug: 'chapters/05-arrays-slices-and-strings' },
          ],
        },
      ],
    }),
  ],
});
