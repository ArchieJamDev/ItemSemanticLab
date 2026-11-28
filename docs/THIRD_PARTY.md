# Third-party components

ItemSemanticLab is distributed under the GNU General Public License v3.0 or later.
The compiled module (`.jmo`) bundles the following third-party component, which is
**not** stored in this repository (`node_modules/` is ignored by git) and is
fetched only to build the module.

## Ace editor, through the npm package `brace`

- Used by `jamovi/js/items-editor.js` for the editor of the item texts.
- Package: `brace` 0.11.1, a browserify-compatible build of the Ace editor.
  Copyright 2013 Thorsten Lorenz. MIT licence.
- Ace: Ajax.org B.V. and contributors. BSD-3-Clause licence.
- Source of the build: `https://registry.npmjs.org/brace/-/brace-0.11.1.tgz`
  (SHA-1 `4896fcc9d544eef45f4bb7660db320d3b379fe58`, SHA-512 integrity
  `Fc8Ne62jJlKHiG/ajlonC4Sd66Pq68fFwK4ihJGNZpGqboc324SQk+lRvMzpPRuJOmfrJefdG8/7JdWX4bzJ2Q==`),
  verified before use.

To rebuild the module, unpack that tarball into `node_modules/brace` (the
`package/` folder of the tarball is the content of `node_modules/brace`).

## Pattern of the editor

jamovi has no multi-line text control. The idea of a custom control that holds a
code editor follows the modules that offer syntax editors (SEMLj, by M. Gallucci,
S. Jentschke and J. Marôco, and jamovi's Rj). No code of those modules is copied.
