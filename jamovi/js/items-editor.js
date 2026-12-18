'use strict';

// -----------------------------------------------------------------------------
// ItemSemanticLab
// Editors of the item texts (one item per line, "id: text") and of the construct
// definitions (one factor per line, "factor name: definition") and of the second-order
// definitions (one general construct per line, "general > factor, factor: definition").
//
// Copyright (C) 2026 Arquímedes De León Chacón Chacón
//
// This file is part of ItemSemanticLab; see the GNU General Public License
// v3.0 or later in the LICENSE file. It bundles the Ace editor through the npm
// package `brace` (MIT licence; Ace is BSD-3-Clause), see docs/THIRD_PARTY.md.
// -----------------------------------------------------------------------------

// -----------------------------------------------------------------------------
// jamovi has no multi-line text control, so the editor is a custom control: an
// empty `CustomControl` of the analysis' user interface (name `itemsEditor`) in
// which this script builds an Ace editor with line numbers.
// The text is kept in the hidden String option `itemsText`, which has no control
// of its own and is reached as `ui.itemsText` (a control that shares the name of
// an option would be a duplicate and jamovi would not load the options panel).
// The pattern is the one used by modules with a syntax editor (SEMLj, Rj); the
// code is our own. The construct definitions have a second editor built the same
// way: the empty control `definitionsEditor` and the hidden option `definitionsText`,
// and the second-order definitions a third one (`generalsEditor`, `generalsText`).
//
// ES: jamovi no tiene un control de texto de varias líneas, así que el editor
// es un control personalizado: un `CustomControl` vacío de la interfaz del
// análisis (nombre `itemsEditor`) en el que este script construye un editor
// Ace con números de línea. El texto se guarda en la
// opción oculta de tipo texto `itemsText`, que no tiene control propio y se
// alcanza como `ui.itemsText` (un control con el nombre de una opción sería un
// duplicado y jamovi no cargaría el panel de opciones). El patrón es el de los
// módulos con editor de sintaxis (SEMLj, Rj); el código es propio. Las
// definiciones de constructo tienen un segundo editor hecho igual: el control
// vacío `definitionsEditor` y la opción oculta `definitionsText`, y las de segundo
// orden un tercero (`generalsEditor`, `generalsText`).
//
// The option is updated when the editor loses focus (not on every key press,
// because jamovi runs the analysis on every change of an option). The editor
// never runs the analysis itself: the user presses "Activate calculations",
// which also takes the focus away from the editor and so writes the text first.
// ES: La opción se actualiza al salir del editor (no con cada tecla, porque
// jamovi ejecuta el análisis en cada cambio de una opción). El editor nunca
// ejecuta el análisis: el usuario pulsa «Activar cálculos», que además quita el
// foco del editor y así escribe antes el texto.
// -----------------------------------------------------------------------------

const ace = require('brace');
require('brace/mode/text');

// The three editors: the control that holds each one, the option that stores its text and
// the example shown while it is empty. The examples show the forms of name that are
// accepted; the words that explain them are in the module's help, not in the editor.
// ES: Los tres editores: el control que contiene cada uno, la opción que guarda su texto y
// el ejemplo que se muestra mientras está vacío. Los ejemplos muestran las formas de
// nombre que se aceptan; las palabras que las explican están en la ayuda del módulo.
const EDITORS = {
    items: {
        control: 'itemsEditor',
        option: 'itemsText',
        height: '300px',
        placeholder:
            'Ho1: If I should find myself in a jam, I could think of many ways to get out of it.\n' +
            'Ho2. Right now, I see myself as being pretty successful.\n' +
            'Ho3) I can think of many ways to reach my current goals.\n' +
            '...'
    },
    definitions: {
        control: 'definitionsEditor',
        option: 'definitionsText',
        height: '140px',
        placeholder:
            'Agency: the perceived capacity to start and keep moving toward one\'s goals.\n' +
            'Pathways: the perceived capacity to find ways to reach one\'s goals.\n' +
            '...'
    },
    generals: {
        control: 'generalsEditor',
        option: 'generalsText',
        height: '90px',
        placeholder:
            'Hope > Agency, Pathways: setting goals and finding ways to reach them.\n' +
            '...'
    }
};

// -----------------------------------------------------------------------------
// One editor of each kind is shared by all the analyses of the session, and jamovi
// hands the options of each analysis to the `update` event (with the id of the
// analysis), not to `loaded`: reading the option in `loaded` finds it empty when a
// saved file is opened. So every analysis keeps its own Ace edit session, created in
// `update` from the saved text, and the option is written through the `ui` of the
// analysis that is on screen. The pattern is the one of the R editor of jamovi.
//
// ES: Un solo editor de cada tipo lo comparten todos los análisis de la sesión, y
// jamovi entrega las opciones de cada análisis al evento `update` (con el id del
// análisis), no a `loaded`: leer la opción en `loaded` la encuentra vacía al abrir
// un archivo guardado. Por eso cada análisis tiene su propia sesión de edición de
// Ace, creada en `update` desde el texto guardado, y la opción se escribe con el
// `ui` del análisis que está en pantalla. El patrón es el del editor de R de jamovi.
// -----------------------------------------------------------------------------

// Read and write the option that stores the text. A failure here must never
// break the loading of the analysis' interface.
// ES: Leer y escribir la opción que guarda el texto. Un fallo aquí nunca debe
// impedir que cargue la interfaz del análisis.
const readOption = function(ui, option) {
    try {
        let value = ui[option].value();
        return (value === null || value === undefined) ? '' : String(value);
    }
    catch (e) {
        console.error('ItemSemanticLab editor: could not read the option ' + option, e);
        return '';
    }
};

const writeOption = function(ui, option, text) {
    try {
        if (ui[option].value() !== text)
            ui[option].setValue(text);
    }
    catch (e) {
        console.error('ItemSemanticLab editor: could not write the option ' + option, e);
    }
};

// Run a handler so that an error is reported in the console instead of
// breaking the whole interface. `this` is the shared context of the events.
// ES: Ejecutar un manejador de modo que un error se informe en la consola en
// lugar de romper toda la interfaz. `this` es el contexto compartido de los eventos.
const safely = function(name, handler) {
    return function(...args) {
        try {
            return handler.apply(this, args);
        }
        catch (e) {
            console.error('ItemSemanticLab editor (' + name + ')', e);
        }
    };
};

// -----------------------------------------------------------------------------
// The list of items for the negatively worded items (Supplier `negSupplier`, target
// option `negItems`). With variables in the factors the items are those variables;
// without them, the names that start the lines of the item texts, read with the same
// rule as R (.is_split_line() in R/shared-helpers.R): "A1: text", or a name with a
// digit followed by ".", ";", ")" or a tab ("Ho2. text"). A line without a name is
// not offered: R gives it "Item n", which changes with the language of jamovi; the
// results say which lines have no name.
// ES: La lista de ítems para los ítems redactados en negativo. Con variables en los
// factores, los ítems son esas variables; sin ellas, los nombres con que empiezan las
// líneas de los textos, leídos con la misma regla que R: «A1: texto», o un nombre con
// un dígito seguido de «.», «;», «)» o tabulador («Ho2. texto»). Una línea sin nombre
// no se ofrece: R le da «Ítem n», que cambia con el idioma de jamovi; los resultados
// dicen qué líneas no tienen nombre.
const COLON = /^([^\s:]+)\s*:\s*\S/;
const PUNCT = /^([^\s:.;)]*[0-9][^\s:.;)]*)([.;)]|\t)\s*\S/;

const lineNames = function(text) {
    let names = [];
    for (let raw of String(text || '').replace(/\r/g, '').split('\n')) {
        let line = raw.trim();
        if (line.length === 0)
            continue;
        let m = COLON.exec(line) || PUNCT.exec(line);
        if (m !== null && names.indexOf(m[1]) === -1)
            names.push(m[1]);
    }
    return names;
};

const factorVariables = function(ui) {
    let names = [];
    let factors = ui.factors.value();
    if (!Array.isArray(factors))
        return names;
    for (let f of factors) {
        let vars = (f && Array.isArray(f.vars)) ? f.vars : [];
        for (let v of vars)
            if (v !== null && v !== undefined && names.indexOf(v) === -1)
                names.push(v);
    }
    return names;
};

// In scenario mode the lines are scenario blocks, not items, and negatively worded items
// do not apply: the list offers nothing (R ignores the box, with a notice).
// ES: En modo escenario las líneas son bloques de escenario, no ítems, y los ítems en
// negativo no se aplican: la lista no ofrece nada.
const scenarioMode = function(ui) {
    try {
        return ui.scenarioMode !== undefined && ui.scenarioMode.value() === true;
    }
    catch (e) {
        return false;
    }
};

const itemNames = function(ui) {
    if (scenarioMode(ui))
        return [];
    let vars = factorVariables(ui);
    return vars.length > 0 ? vars : lineNames(readOption(ui, 'itemsText'));
};

// The helper that turns values into the items of a list. jamovi gives it to the events
// of a module as the free variable `utils` (with `FormatDef`). The events context (`this`)
// has it only in modules of the old kind (jus 2.0): in a jus 3.0 module like this one
// `this.valuesToItems` does not exist, and calling it left the list empty (1.4.0 to 1.7.0).
// ES: La función que convierte valores en los elementos de una lista. jamovi la da a los
// eventos de un módulo como la variable libre `utils` (junto con `FormatDef`). El contexto
// de los eventos (`this`) solo la tiene en módulos antiguos (jus 2.0): en un módulo jus 3.0
// como este `this.valuesToItems` no existe, y llamarla dejaba la lista vacía.
const toItems = function(values, context) {
    if (typeof utils !== 'undefined' && utils !== null && typeof utils.valuesToItems === 'function')
        return utils.valuesToItems(values, FormatDef.term);
    if (context !== undefined && context !== null && typeof context.valuesToItems === 'function')
        return context.valuesToItems(values, FormatDef.term);
    throw new Error('valuesToItems is not available');
};

// Fill the list with the current item names and take out of the box the names that
// are no longer items.
// ES: Llenar la lista con los nombres actuales de los ítems y sacar de la caja los
// nombres que ya no son ítems.
const refreshNegItems = function(ui, context) {
    if (ui.negSupplier === undefined)
        return;
    let names = itemNames(ui);
    let terms = names.map((n) => [n]);
    ui.negSupplier.setValue(toItems(terms, context));
    pruneNegItems(ui, names);
};

// With no names at all (texts not read yet) nothing is taken out, so that a saved
// choice is never lost while the analysis loads.
// ES: Sin ningún nombre (textos aún sin leer) no se saca nada, para que una elección
// guardada nunca se pierda mientras carga el análisis.
const pruneNegItems = function(ui, names) {
    if (names.length === 0)
        return;
    let chosen = ui.negItems.value();
    if (Array.isArray(chosen)) {
        let kept = chosen.filter((t) => Array.isArray(t) && t.length === 1 && names.indexOf(t[0]) !== -1);
        if (kept.length !== chosen.length)
            ui.negItems.setValue(kept);
    }
};

// Show the text of the analysis `id` in one editor (`state` is that editor's state).
// ES: Mostrar en un editor el texto del análisis `id`.
const showSession = function(state, ui, id) {
    state.ui = ui;
    if (state.editor === undefined || state.editor === null)
        return;
    let text = readOption(ui, state.spec.option);
    let session = state.sessions[id];
    if (session === undefined) {
        session = ace.createEditSession(text, 'ace/mode/text');
        session.setUseWrapMode(true);
        state.sessions[id] = session;
    }
    else if (session.getValue() !== text && !state.editor.isFocused()) {
        session.setValue(text);
    }
    state.editor.setSession(session);
    state.editor.resize();
    state.togglePlaceholder();
};

// Build the boxes of one editor inside its empty control.
// ES: Construir las cajas de un editor dentro de su control vacío.
const build = function(ui, spec) {

    // jamovi lays the panel out on a CSS grid whose columns are as wide as their content
    // ("max-content") unless the control stretches. The editor's own elements are absolutely
    // positioned, so they have no width of their own and the column shrank to almost nothing
    // (jamovi 28.11). The Label around the editor stretches (stretchFactor: 1 in semsim.u.yaml),
    // and the box has a minimum width so that it never collapses whatever the layout does.
    // ES: jamovi distribuye el panel en una cuadrícula CSS cuyas columnas miden lo que su
    // contenido ("max-content") salvo que el control se estire. Los elementos del editor tienen
    // posición absoluta, así que no tienen ancho propio y la columna quedaba casi sin ancho
    // (jamovi 28.11). La etiqueta que rodea al editor se estira (stretchFactor: 1 en
    // semsim.u.yaml) y la caja tiene un ancho mínimo para que nunca se colapse.
    let $contents = ui[spec.control].el;
    $contents.style.width = '100%';
    $contents.style.minWidth = '280px';
    $contents.style.boxSizing = 'border-box';
    $contents.style.display = 'flex';
    $contents.style.flexDirection = 'column';
    // The editor's styles are set on its own elements, so nothing outside it is affected.
    // ES: Los estilos del editor se ponen en sus propios elementos, así que no afectan a nada más.
    let box = document.createElement('div');
    box.className = 'isl-editor-box';
    Object.assign(box.style, {
        marginBottom: '6px', flexGrow: '1', display: 'flex', flexDirection: 'column',
        position: 'relative', width: '100%', minWidth: '280px', height: spec.height,
        overflow: 'hidden', boxSizing: 'border-box' });
    let editor = document.createElement('div');
    editor.className = 'isl-editor';
    Object.assign(editor.style, {
        position: 'absolute', top: '0', left: '0', right: '0', bottom: '0',
        border: '1px solid #AAAAAA', fontSize: '13px' });
    let placeholder = document.createElement('div');
    placeholder.className = 'isl-placeholder';
    Object.assign(placeholder.style, {
        position: 'absolute', top: '4px', left: '56px', right: '40px', color: '#AAAAAA',
        fontFamily: "Consolas, 'Courier New', monospace", fontSize: '13px', lineHeight: '1.4',
        whiteSpace: 'pre-wrap', pointerEvents: 'none', zIndex: '5' });
    placeholder.textContent = spec.placeholder;
    box.appendChild(editor);
    box.appendChild(placeholder);
    $contents.appendChild(box);
};

// Start the Ace editor of one control (from `loaded`) and return its state.
// ES: Iniciar el editor Ace de un control (desde `loaded`) y devolver su estado.
const start = function(ui, spec) {
    let $contents = ui[spec.control].el;
    let $editor = $contents.querySelector('.isl-editor');
    if ($editor === null)
        return null;
    let $placeholder = $contents.querySelector('.isl-placeholder');
    let state = { spec: spec, ui: ui, sessions: {} };
    state.editor = ace.edit($editor);
    state.editor.$blockScrolling = Infinity;   // disable a warning
    state.editor.getSession().setMode('ace/mode/text');
    state.editor.getSession().setUseWrapMode(true);
    state.editor.setShowPrintMargin(false);
    state.editor.setHighlightActiveLine(false);

    state.togglePlaceholder = () => {
        $placeholder.style.display = state.editor.getValue().length === 0 ? 'block' : 'none';
    };
    state.editor.on('change', state.togglePlaceholder);
    state.editor.on('changeSession', state.togglePlaceholder);

    state.editor.on('blur', () => {
        if (state.ui !== undefined) {
            writeOption(state.ui, spec.option, state.editor.getValue());
            if (spec.option === 'itemsText')
                safely('refresh negItems', refreshNegItems)(state.ui, state.context);
        }
    });
    return state;
};

const events = {

    creating: safely('creating', function(ui) {
        build(ui, EDITORS.items);
    }),

    creatingDefinitions: safely('creatingDefinitions', function(ui) {
        build(ui, EDITORS.definitions);
    }),

    creatingGenerals: safely('creatingGenerals', function(ui) {
        build(ui, EDITORS.generals);
    }),

    loaded: safely('loaded', function(ui) {
        this.states = {};
        for (let key of Object.keys(EDITORS)) {
            let state = safely('loaded ' + key, start)(ui, EDITORS[key]);
            if (state === null || state === undefined)
                continue;
            state.context = this;
            this.states[key] = state;
            // an `update` that arrived before the editor existed
            if (this.pending !== undefined)
                showSession(state, this.pending.ui, this.pending.id);
            else
                showSession(state, ui, 'first');
        }
    }),

    onUpdateNegSupplier: safely('onUpdateNegSupplier', function(ui) {
        refreshNegItems(ui, this);
    }),

    onChangeNegSupplier: safely('onChangeNegSupplier', function(ui) {
        pruneNegItems(ui, itemNames(ui));
    }),

    onItemsChanged: safely('onItemsChanged', function(ui) {
        refreshNegItems(ui, this);
    }),

    update: safely('update', function(ui, event) {
        let id = (event !== undefined && event !== null && event.id !== undefined) ? event.id : 'first';
        if (this.states === undefined)
            this.pending = { ui: ui, id: id };
        else
            for (let key of Object.keys(this.states))
                safely('update ' + key, showSession)(this.states[key], ui, id);
        safely('update negItems', refreshNegItems)(ui, this);
    })
};

module.exports = events;
