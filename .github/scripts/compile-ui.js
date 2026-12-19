'use strict';
// Compile the analyses of the module (YAML -> options panel JavaScript, bundled with
// browserify) with the jamovi compiler that jmvtools ships, the way `jmc --build` does,
// and write the R header it generates next to the committed one for comparison.
// Usage: node compile-ui.js <compiler dir> <module dir> <output dir>
// ES: Compila los análisis del módulo con el compilador de jamovi que trae jmvtools,
// como hace `jmc --build`, y escribe el encabezado de R que genera para compararlo.
const path = require('path');
const fs = require('fs');
const [jc, src, out] = process.argv.slice(2);
const req = (m) => require(require.resolve(m, { paths: [jc] }));
const fse = req('fs-extra');
// jamovi-compiler bundled the panel with browserify until jmvtools 28; the compiler shipped
// with jmvtools 29.0 bundles with esbuild-wasm and no longer carries browserify. Use the
// bundler that the compiler has.
// ES: jamovi-compiler empaquetaba el panel con browserify hasta jmvtools 28; el de jmvtools
// 29.0 usa esbuild-wasm y ya no trae browserify. Se usa el empaquetador que tenga.
const has = (m) => { try { require.resolve(m, { paths: [jc] }); return true; } catch (e) { return false; } };
const browserify = has('browserify') ? req('browserify') : null;
const esbuild = browserify === null && has('esbuild-wasm') ? req('esbuild-wasm') : null;
if (browserify === null && esbuild === null)
    throw new Error('the compiler has neither browserify nor esbuild-wasm');
const yaml = req('js-yaml');
const { pathToFileURL } = require('url');
// Older compilers are CommonJS, newer ones are ES modules (export default).
// ES: Los compiladores antiguos son CommonJS y los nuevos módulos ES.
const load = async (file) => {
    let m;
    try { m = require(file); }
    catch (e) { m = await import(pathToFileURL(file).href); }
    return (m && m.default) ? m.default : m;
};

const defDir = path.join(src, 'jamovi');
const jsSrc = path.join(defDir, 'js');
const jsBuild = path.join(out, 'js');
fse.removeSync(out);
fse.copySync(jsSrc, jsBuild);   // as jmc does: jamovi/js, with its node_modules, goes to build/js
fse.mkdirpSync(path.join(out, 'ui'));
fse.mkdirpSync(path.join(out, 'R'));

let refs = {};
const refsPath = path.join(defDir, '00refs.yaml');
if (fs.existsSync(refsPath))
    refs = yaml.load(fs.readFileSync(refsPath, 'utf-8')).refs || {};

(async () => {
    const uicompiler = await load(path.join(jc, 'uicompiler.js'));
    const compiler = await load(path.join(jc, 'compiler.js'));
    for (const f of fs.readdirSync(defDir).filter((f) => f.endsWith('.a.yaml'))) {
        const b = path.basename(f, '.a.yaml');
        const a = path.join(defDir, f);
        compiler(path.basename(src), a, path.join(defDir, b + '.r.yaml'),
                 path.join(jc, 'header.template'), path.join(out, 'R', b + '.h.R'), refs);
        const s = path.join(jsBuild, b + '.src.js');
        uicompiler(a, path.join(defDir, b + '.u.yaml'), path.join(jsSrc, b + '.js'), b,
                   path.join(jc, 'src.template'), s);
        const u = path.join(out, 'ui', b + '.js');
        if (browserify !== null)
            await new Promise((resolve, reject) =>
                browserify(s, { standalone: 'module' }).bundle((e, buf) => {
                    if (e) return reject(e);
                    fs.writeFileSync(u, buf);
                    resolve();
                }));
        else
            await esbuild.build({ entryPoints: [s], bundle: true, format: 'iife',
                                  globalName: 'module', platform: 'browser',
                                  outfile: u, logLevel: 'warning' });
        console.log('compiled ' + b + ': ' + fs.statSync(u).size + ' bytes');
    }
})().catch((e) => { console.error('FAILED: ' + (e && e.stack ? e.stack : e)); process.exit(1); });
