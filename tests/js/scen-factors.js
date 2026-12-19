// -----------------------------------------------------------------------------
// Test of the factors of the scenarios in the options panel (jamovi/js/items-editor.js),
// outside jamovi: `node tests/js/scen-factors.js`. It mimics what jamovi gives the
// events of a jus 3.0 module: the free variables `utils` (with valuesToItems) and
// `FormatDef`, and an events context (`this`) WITHOUT valuesToItems (lesson of 1.4.0 to
// 1.7.0, when the list of the reversed items stayed empty). Ace (brace) is stubbed.
// ES: Prueba de los factores de los escenarios en el panel de opciones, fuera de jamovi.
// Imita lo que jamovi da a los eventos de un módulo jus 3.0: las variables libres `utils`
// y `FormatDef`, y un contexto de eventos SIN valuesToItems. Ace se sustituye.
// -----------------------------------------------------------------------------
'use strict';
const path = require('path');
const Module = require('module');
const assert = require('assert');

const resolve = Module._resolveFilename;
Module._resolveFilename = function(request, ...rest) {
    if (request === 'brace' || request.startsWith('brace/'))
        return path.join(__dirname, 'brace-stub.js');
    return resolve.call(this, request, ...rest);
};
require.cache[path.join(__dirname, 'brace-stub.js')] = {
    id: 'brace', filename: 'brace', loaded: true, exports: { edit: () => ({}), createEditSession: () => ({}) } };

global.FormatDef = { term: { name: 'term' } };
global.utils = { valuesToItems: (values, format) => values.map((v) => ({ value: { raw: v, format: format } })) };

const events = require(path.join(__dirname, '..', '..', 'jamovi', 'js', 'items-editor.js'));

const option = (v) => ({ v: v, value() { return this.v; }, setValue(x) { this.v = x; this.writes += 1; }, writes: 0 });
const makeUi = (items, defs, mode, boxes) => ({
    itemsText: option(items), definitionsText: option(defs), scenarioMode: option(mode),
    factors: option([{ label: 'Factor 1', vars: [] }]), negSupplier: option([]), negItems: option([]),
    scenSupplier: option([]), scenFactors: option(boxes === undefined ? [] : boxes) });
const context = {};   // jus 3.0: no valuesToItems here
const offered = (ui) => ui.scenSupplier.value().map((x) => x.value.raw[0]);

const ITEMS = [
    'E01', 'ESCENARIO: Un cliente reclama en voz alta.', 'A [alto]: Escucho.', 'B [bajo]: Me voy.', '',
    'E02', 'SITUACIÓN: Un compañero falla.', 'A [high]: Le ayudo.', 'B [low]: Lo ignoro.', '',
    'E03:', 'SCENARIO: Llega un plazo.', 'A [3]: Planifico.', 'B [1]: Espero.', '',
    'SCENARIO: Sin identificador.', 'A [high]: x', 'B [low]: y', '',
    'E01', 'SCENARIO: Repetido.', 'A [high]: x', 'B [low]: y'
].join('\n');
const DEFS = [
    'Dominio: atención al público.',
    'Liderazgo: orientar al equipo hacia sus metas.',
    'Comunicación: transmitir ideas con claridad.',
    'Esto es una definición sin nombre porque tiene muchas palabras antes: de los dos puntos.',
    'General > Liderazgo, Comunicación: competencias sociales.'
].join('\n');

// 1. The list offers the identified scenarios, made unique as in R; a box per definition.
let ui = makeUi(ITEMS, DEFS, true);
events.update.call(context, ui, { id: 1 });
assert.deepStrictEqual(offered(ui), ['E01', 'E02', 'E03', 'E01_1']);
assert.deepStrictEqual(ui.scenFactors.value(), [
    { label: 'Liderazgo', vars: [] }, { label: 'Comunicación', vars: [] }]);

// 2. Dragged scenarios are kept; one scenario in two boxes; a removed scenario goes out.
ui.scenFactors.setValue([
    { label: 'Liderazgo', vars: [['E01'], ['E02']] }, { label: 'Comunicación', vars: [['E02'], ['E09']] }]);
events.onChangeScenSupplier.call(context, ui);
assert.deepStrictEqual(ui.scenFactors.value(), [
    { label: 'Liderazgo', vars: [['E01'], ['E02']] }, { label: 'Comunicación', vars: [['E02']] }]);

// 3. Renaming a definition keeps its box (same number of definitions).
ui.definitionsText.setValue(DEFS.replace('Comunicación:', 'Comunicación asertiva:'));
events.update.call(context, ui, { id: 1 });
assert.deepStrictEqual(ui.scenFactors.value(), [
    { label: 'Liderazgo', vars: [['E01'], ['E02']] }, { label: 'Comunicación asertiva', vars: [['E02']] }]);

// 4. A new definition adds a box; a deleted one takes its box out; capitals do not matter.
ui.definitionsText.setValue('liderazgo: a.\nEmpatía: b.\nComunicación asertiva: c.');
events.update.call(context, ui, { id: 1 });
assert.deepStrictEqual(ui.scenFactors.value(), [
    { label: 'liderazgo', vars: [['E01'], ['E02']] }, { label: 'Empatía', vars: [] },
    { label: 'Comunicación asertiva', vars: [['E02']] }]);

// 5. Without definitions or scenarios (texts not read yet) nothing is touched.
let before = JSON.stringify(ui.scenFactors.value());
ui.definitionsText.setValue('');
events.update.call(context, ui, { id: 1 });
ui.itemsText.setValue('');
events.update.call(context, ui, { id: 1 });
assert.strictEqual(JSON.stringify(ui.scenFactors.value()), before);

// 6. Outside situational judgement items the list is empty and the boxes are kept.
ui = makeUi(ITEMS, DEFS, false, [{ label: 'Liderazgo', vars: [['E01']] }]);
events.update.call(context, ui, { id: 2 });
assert.deepStrictEqual(offered(ui), []);
assert.deepStrictEqual(ui.scenFactors.value(), [{ label: 'Liderazgo', vars: [['E01']] }]);
// ... and checking the box fills them at once.
ui.scenarioMode.setValue(true);
events.onScenarioModeChanged.call(context, ui);
assert.deepStrictEqual(offered(ui), ['E01', 'E02', 'E03', 'E01_1']);
assert.strictEqual(ui.scenFactors.value().length, 2);

// 7. No writing when nothing changed (jamovi would run the analysis again).
let writes = ui.scenFactors.writes;
events.onChangeScenSupplier.call(context, ui);
assert.strictEqual(ui.scenFactors.writes, writes);

// 8. The reversed items still work as before (item mode, names from the lines).
ui = makeUi('A1: uno\nA2: dos', '', false);
events.update.call(context, ui, { id: 3 });
assert.deepStrictEqual(ui.negSupplier.value().map((x) => x.value.raw[0]), ['A1', 'A2']);

console.log('scen-factors: all checks passed');
