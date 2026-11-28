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

const PLACEHOLDER =
    'Ho1: If I should find myself in a jam, I could think of many ways to get out of it.\n' +
    'Ho2: Right now, I see myself as being pretty successful.\n' +
    '...';

const css = `
.isl-editor-box {
    margin-bottom: 6px;
    flex-grow: 1;
    display: flex;
    flex-direction: column;
    position: relative;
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

let editor = null;

let node = document.createElement('style');
node.innerHTML = css;
document.body.appendChild(node);

// Press the "Activate calculations" button of the analysis.
// ES: Pulsar el botón «Activar cálculos» del análisis.
// (defined below, after the option helpers)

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
        ui.itemsText.setValue(text);
    }
    catch (e) {
        console.error('ItemSemanticLab editor: could not write the option', e);
    }
};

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
// breaking the whole interface.
// ES: Ejecutar un manejador de modo que un error se informe en la consola en
// lugar de romper toda la interfaz.
const safely = function(name, handler) {
    return function(ui) {
        try {
            handler(ui);
        }
        catch (e) {
            console.error('ItemSemanticLab editor (' + name + ')', e);
        }
    };
};

const events = {

    creating: safely('creating', function(ui) {

        let $contents = ui.itemsEditor.el;
        $contents.style.width = '100%';
        $contents.style.minWidth = '320px';
        $contents.style.display = 'flex';
        $contents.style.flexDirection = 'column';
        $contents.insertAdjacentHTML('beforeend', `
            <div class="isl-editor-box">
                <div class="isl-editor"></div>
                <div class="isl-placeholder"></div>
                <div class="isl-toolbar"><div class="isl-run" title="Run"></div></div>
                <div class="isl-info">Ctrl + Shift + Enter to run</div>
            </div>`);

        let $info = $contents.querySelector('.isl-info');
        if (navigator.platform === 'MacIntel')
            $info.textContent = '⌘ + Shift + Enter to run';

        $contents.querySelector('.isl-placeholder').textContent = PLACEHOLDER;

        $contents.querySelector('.isl-run').addEventListener('click', () => {
            if (editor !== null)
                writeOption(ui, editor.getValue());
            runCalculations(ui);
        });
    }),

    loaded: safely('loaded', function(ui) {

        let $contents = ui.itemsEditor.el;
        $contents.style.width = '100%';
        $contents.style.minWidth = '320px';
        let $placeholder = $contents.querySelector('.isl-placeholder');

        editor = ace.edit($contents.querySelector('.isl-editor'));
        editor.$blockScrolling = Infinity;   // disable a warning
        editor.getSession().setMode('ace/mode/text');
        editor.getSession().setUseWrapMode(true);
        editor.setShowPrintMargin(false);
        editor.setHighlightActiveLine(false);

        editor.setValue(readOption(ui), -1);

        let togglePlaceholder = () => {
            $placeholder.style.display = editor.getValue().length === 0 ? 'block' : 'none';
        };
        togglePlaceholder();
        editor.on('change', togglePlaceholder);

        editor.on('blur', () => {
            writeOption(ui, editor.getValue());
        });

        editor.commands.addCommand({
            name: 'runCalculations',
            bindKey: { win: 'Ctrl-Shift-Enter', mac: 'Command-Shift-Enter' },
            exec: () => {
                writeOption(ui, editor.getValue());
                runCalculations(ui);
            }
        });

        editor.resize();
    })
};

module.exports = events;
