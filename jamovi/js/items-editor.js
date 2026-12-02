'use strict';

// -----------------------------------------------------------------------------
// ItemSemanticLab
// Editor of the item texts (one item per line, "id: text").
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
// which this script builds an Ace editor with line numbers and a run button.
// The text is kept in the hidden String option `itemsText`, which has no control
// of its own and is reached as `ui.itemsText` (a control that shares the name of
// an option would be a duplicate and jamovi would not load the options panel).
// The pattern is the one used by modules with a syntax editor (SEMLj, Rj); the
// code is our own.
//
// ES: jamovi no tiene un control de texto de varias líneas, así que el editor
// es un control personalizado: un `CustomControl` vacío de la interfaz del
// análisis (nombre `itemsEditor`) en el que este script construye un editor
// Ace con números de línea y un botón de ejecutar. El texto se guarda en la
// opción oculta de tipo texto `itemsText`, que no tiene control propio y se
// alcanza como `ui.itemsText` (un control con el nombre de una opción sería un
// duplicado y jamovi no cargaría el panel de opciones). El patrón es el de los
// módulos con editor de sintaxis (SEMLj, Rj); el código es propio.
//
// The option is updated when the editor loses focus and with Ctrl + Shift +
// Enter or the run button (not on every key press, because jamovi runs the
// analysis on every change of an option).
// ES: La opción se actualiza al salir del editor y con Ctrl + Mayús + Enter o
// el botón de ejecutar (no con cada tecla, porque jamovi ejecuta el análisis
// en cada cambio de una opción).
// -----------------------------------------------------------------------------

const ace = require('brace');
require('brace/mode/text');

// The example shows the forms of name that are accepted (colon, period, parenthesis); the words
// that explain them are in the instructions of the analysis, which are translated.
// ES: El ejemplo muestra las formas de nombre que se aceptan (dos puntos, punto, paréntesis); las
// palabras que las explican están en las instrucciones del análisis, que sí se traducen.
const PLACEHOLDER =
    'Ho1: If I should find myself in a jam, I could think of many ways to get out of it.\n' +
    'Ho2. Right now, I see myself as being pretty successful.\n' +
    'Ho3) I can think of many ways to reach my current goals.\n' +
    '...';

const css = `
/* The "Add New Factor" button is a sticky cell at the bottom of the list of factors with a stacking
   level (10) below that of the items of the list (111), so the name of a factor and the icons of
   the type of variable were painted over it. The button goes above them in this list only.
   ES: El botón «Agregar un factor» es una celda pegajosa al fondo de la lista de factores con un
   nivel de apilamiento (10) menor que el de los ítems de la lista (111), así que el nombre de un
   factor y los iconos del tipo de variable se pintaban encima. El botón pasa por encima, solo en
   esta lista. */
.isl-factors .silky-option-list-filler {
    z-index: 200 !important;
}
.isl-editor-box {
    margin-bottom: 6px;
    flex-grow: 1;
    display: flex;
    flex-direction: column;
    position: relative;
    width: 100%;
    height: 300px;
}
.isl-editor {
    position: absolute;
    top: 0;
    left: 0;
    right: 0;
    bottom: 0;
    border: 1px solid #AAAAAA;
    font-size: 13px;
}
.isl-placeholder {
    position: absolute;
    top: 4px;
    left: 56px;
    right: 40px;
    color: #AAAAAA;
    font-family: Consolas, 'Courier New', monospace;
    font-size: 13px;
    line-height: 1.4;
    white-space: pre-wrap;
    pointer-events: none;
    z-index: 5;
}
.isl-toolbar {
    position: absolute;
    top: 4px;
    right: 24px;
    z-index: 10;
}
.isl-run {
    width: 21px;
    height: 21px;
    border-radius: 2px;
    cursor: pointer;
    background-size: 80% auto;
    background-position: center;
    background-repeat: no-repeat;
    background-image: url('data:image/svg+xml;utf8,<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20"><polygon points="4,2 17,10 4,18" fill="%23228B22"/></svg>');
}
.isl-run:hover {
    background-color: #EEEEEE;
}
.isl-path {
    width: 100%;
    box-sizing: border-box;
    padding: 4px 6px;
    border: 1px solid #AAAAAA;
    font-family: Consolas, 'Courier New', monospace;
    font-size: 13px;
}
.isl-info {
    position: absolute;
    bottom: 4px;
    right: 18px;
    color: #666666;
    font-size: 11px;
    pointer-events: none;
    z-index: 10;
}
`;

let node = document.createElement('style');
node.innerHTML = css;
document.body.appendChild(node);

// -----------------------------------------------------------------------------
// One editor is shared by all the analyses of the session, and jamovi hands the
// options of each analysis to the `update` event (with the id of the analysis),
// not to `loaded`: reading the option in `loaded` finds it empty when a saved
// file is opened. So every analysis keeps its own Ace edit session, created in
// `update` from the saved text, and the option is written through the `ui` of the
// analysis that is on screen. The pattern is the one of the R editor of jamovi.
//
// ES: Un solo editor lo comparten todos los análisis de la sesión, y jamovi
// entrega las opciones de cada análisis al evento `update` (con el id del
// análisis), no a `loaded`: leer la opción en `loaded` la encuentra vacía al abrir
// un archivo guardado. Por eso cada análisis tiene su propia sesión de edición de
// Ace, creada en `update` desde el texto guardado, y la opción se escribe con el
// `ui` del análisis que está en pantalla. El patrón es el del editor de R de jamovi.
// -----------------------------------------------------------------------------

// Read and write the option that stores the text. A failure here must never
// break the loading of the analysis' interface.
// ES: Leer y escribir la opción que guarda el texto. Un fallo aquí nunca debe
// impedir que cargue la interfaz del análisis.
const readOption = function(ui) {
    try {
        let value = ui.itemsText.value();
        return (value === null || value === undefined) ? '' : String(value);
    }
    catch (e) {
        console.error('ItemSemanticLab editor: could not read the option', e);
        return '';
    }
};

const writeOption = function(ui, text) {
    try {
        if (ui.itemsText.value() !== text)
            ui.itemsText.setValue(text);
    }
    catch (e) {
        console.error('ItemSemanticLab editor: could not write the option', e);
    }
};

// Press the "Activate calculations" button of the analysis.
// ES: Pulsar el botón «Activar cálculos» del análisis.
const runCalculations = function(ui) {
    try {
        if (ui.run === undefined || ui.run.el === undefined)
            return;
        let button = ui.run.el.querySelector('button, [role=button]') || ui.run.el;
        button.click();
    }
    catch (e) {
        console.error('ItemSemanticLab editor: could not press the run button', e);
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

// Show the text of the analysis `id` in the editor.
// ES: Mostrar en el editor el texto del análisis `id`.
const showSession = function(context, ui, id) {
    context.ui = ui;
    if (context.editor === undefined || context.editor === null)
        return;
    if (context.sessions === undefined)
        context.sessions = {};
    let session = context.sessions[id];
    if (session === undefined) {
        session = ace.createEditSession(readOption(ui), 'ace/mode/text');
        session.setUseWrapMode(true);
        context.sessions[id] = session;
    }
    else if (session.getValue() !== readOption(ui) && !context.editor.isFocused()) {
        session.setValue(readOption(ui));
    }
    context.editor.setSession(session);
    context.editor.resize();
    context.togglePlaceholder();
};

// The box for the full path of the file of the user's own model: a one-line input as wide as
// the editor above (a path is long and a jamovi TextBox is narrow). The option `customPath`
// has no control of its own, like `itemsText`. Every analysis has its own input, so no
// shared state is needed: the handlers work on the `ui` they receive.
// ES: La caja para la ruta completa del archivo del modelo propio: un campo de una línea tan
// ancho como el editor de arriba (una ruta es larga y un TextBox de jamovi es angosto). La
// opción `customPath` no tiene control propio, como `itemsText`. Cada análisis tiene su
// propio campo, así que no hace falta estado compartido: los manejadores trabajan con el
// `ui` que reciben.
const syncPath = function(ui) {
    try {
        let input = ui.pathEditor.el.querySelector('input');
        if (input === null || document.activeElement === input)
            return;
        let value = ui.customPath.value();
        input.value = (value === null || value === undefined) ? '' : String(value);
    }
    catch (e) {
        console.error('ItemSemanticLab path box: could not read the option', e);
    }
};

const events = {

    creatingPath: safely('creatingPath', function(ui) {
        let $box = ui.pathEditor.el;
        $box.style.width = '100%';
        $box.style.minWidth = '520px';
        $box.insertAdjacentHTML('beforeend',
            '<input type="text" class="isl-path" spellcheck="false" placeholder="D:\\models\\my-model-Q8_0.gguf">');
        let input = $box.querySelector('input');
        const commit = function() {
            try {
                let text = input.value.trim();
                if (ui.customPath.value() !== text)
                    ui.customPath.setValue(text);
            }
            catch (e) {
                console.error('ItemSemanticLab path box: could not write the option', e);
            }
        };
        input.addEventListener('blur', commit);
        input.addEventListener('keydown', function(event) {
            if (event.key === 'Enter')
                commit();
        });
        syncPath(ui);
    }),

    creating: safely('creating', function(ui) {

        let $contents = ui.itemsEditor.el;
        $contents.style.width = '100%';
        $contents.style.minWidth = '520px';
        $contents.style.display = 'flex';
        $contents.style.flexDirection = 'column';
        $contents.insertAdjacentHTML('beforeend', `
            <div class="isl-editor-box">
                <div class="isl-editor"></div>
                <div class="isl-placeholder"></div>
                <div class="isl-toolbar"><div class="isl-run"></div></div>
                <div class="isl-info"></div>
            </div>`);

        $contents.querySelector('.isl-run').title = _('Run');
        let $info = $contents.querySelector('.isl-info');
        $info.textContent = navigator.platform === 'MacIntel' ? _('⌘ + Shift + Enter to run') : _('Ctrl + Shift + Enter to run');

        $contents.querySelector('.isl-placeholder').textContent = PLACEHOLDER;

        $contents.querySelector('.isl-run').addEventListener('click', () => {
            if (this.editor !== undefined && this.editor !== null && this.ui !== undefined) {
                writeOption(this.ui, this.editor.getValue());
                runCalculations(this.ui);
            }
        });
    }),

    loaded: safely('loaded', function(ui) {

        syncPath(ui);
        try {
            ui.factors.el.classList.add('isl-factors');
        }
        catch (e) {
            console.error('ItemSemanticLab: could not mark the list of factors', e);
        }

        let $contents = ui.itemsEditor.el;
        let $placeholder = $contents.querySelector('.isl-placeholder');

        this.ui = ui;
        this.sessions = {};
        this.editor = ace.edit($contents.querySelector('.isl-editor'));
        this.editor.$blockScrolling = Infinity;   // disable a warning
        this.editor.getSession().setMode('ace/mode/text');
        this.editor.getSession().setUseWrapMode(true);
        this.editor.setShowPrintMargin(false);
        this.editor.setHighlightActiveLine(false);

        this.togglePlaceholder = () => {
            $placeholder.style.display = this.editor.getValue().length === 0 ? 'block' : 'none';
        };
        this.editor.on('change', this.togglePlaceholder);
        this.editor.on('changeSession', this.togglePlaceholder);

        this.editor.on('blur', () => {
            if (this.ui !== undefined)
                writeOption(this.ui, this.editor.getValue());
        });

        this.editor.commands.addCommand({
            name: 'runCalculations',
            bindKey: { win: 'Ctrl-Shift-Enter', mac: 'Command-Shift-Enter' },
            exec: () => {
                writeOption(this.ui, this.editor.getValue());
                runCalculations(this.ui);
            }
        });

        // an `update` that arrived before the editor existed
        if (this.pending !== undefined)
            showSession(this, this.pending.ui, this.pending.id);
        else
            showSession(this, ui, 'first');
    }),

    update: safely('update', function(ui, event) {
        syncPath(ui);
        let id = (event !== undefined && event !== null && event.id !== undefined) ? event.id : 'first';
        if (this.editor === undefined || this.editor === null)
            this.pending = { ui: ui, id: id };
        else
            showSession(this, ui, id);
    })
};

module.exports = events;
