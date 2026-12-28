// Builds assets/portal_plus/portal_plus.js. See README.md.
// PORTAL_PLUS_MODULES may name a node_modules folder kept somewhere else.
import { createRequire } from 'node:module';
import { readFileSync, statSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const modules = process.env.PORTAL_PLUS_MODULES || join(here, 'node_modules');
const require = createRequire(join(modules, 'x.js'));
const esbuild = require('esbuild');
const postcss = require('postcss');
const tailwind = require('tailwindcss');
const autoprefixer = require('autoprefixer');

const config = (await import('./tailwind.config.js')).default;
config.content = [join(here, 'src/components/**/*.jsx').replaceAll('\\', '/')];

const outfile = join(here, '../../assets/portal_plus/portal_plus.js');
await esbuild.build({
  absWorkingDir: here,
  entryPoints: ['src/entry.js'],
  inject: ['src/shim.js'],
  outfile,
  bundle: true,
  minify: true,
  format: 'iife',
  charset: 'utf8',
  target: ['chrome90', 'safari15'],
  jsx: 'automatic',
  nodePaths: [modules],
  define: { 'process.env.NODE_ENV': '"production"' },
  loader: { '.png': 'dataurl' },
  legalComments: 'inline',
  plugins: [{
    name: 'styles',
    setup(build) {
      // The entry adds the finished stylesheet once, so the pages need not.
      build.onLoad({ filter: /content\.css$/ }, async ({ path }) => {
        const { css } = await postcss([tailwind(config), autoprefixer]).process(
          readFileSync(path, 'utf8') + readFileSync(join(here, 'src/phone.css'), 'utf8'),
          { from: path },
        );
        return { contents: (await esbuild.transform(css, { loader: 'css', minify: true })).code, loader: 'text' };
      });
    },
  }],
});
console.log(`${outfile}: ${Math.round(statSync(outfile).size / 1024)} KB`);
