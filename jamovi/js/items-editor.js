'use strict';

// -----------------------------------------------------------------------------
// ItemSemanticLab
// Editor of the item texts (one item per line, "id: text").
//
// Copyright (C) 2026 Arquímedes De León Chacón Chacón
//
// This file is part of ItemSemanticLab; see the GNU General Public License
// v3.0 or later in the LICENSE file.
// -----------------------------------------------------------------------------

// -----------------------------------------------------------------------------
// jamovi has no multi-line text control, so the editor is a custom control: an
// empty `CustomControl` of the analysis' user interface (name `itemsText`,
// bound to the String option of the same name) in which this script builds a
// text box. The pattern is the one used by modules with a syntax editor
// (SEMLj, Rj); the code is our own.
//
// ES: jamovi no tiene un control de texto de varias líneas, así que el editor
// es un control personalizado: un `CustomControl` vacío de la interfaz del
// análisis (nombre `itemsText`, enlazado a la opción de texto del mismo
// nombre) en el que este script construye una caja de texto. El patrón es el
// de los módulos con editor de sintaxis (SEMLj, Rj); el código es propio.
//
// The option is updated when the box loses focus and with Ctrl + Shift +
// Enter (not on every key press, because jamovi runs the analysis on every
// change of an option).
// ES: La opción se actualiza al salir de la caja y con Ctrl + Mayús + Enter
// (no con cada tecla, porque jamovi ejecuta el análisis en cada cambio de una
// opción).
// -----------------------------------------------------------------------------

const css = `
.isl-editor-box {
    margin-bottom: 6px;
    flex-grow: 1;
    display: flex;
    flex-direction: column;
    position: relative;
    height: 260px;
}
.isl-editor {
    flex-grow: 1;
    resize: vertical;
    border: 1px solid #AAAAAA;
    padding: 4px 6px;
    font-family: Consolas, 'Courier New', monospace;
    font-size: 13px;
    line-height: 1.4;
    white-space: pre;
    overflow: auto;
}
.isl-info {
    position: absolute;
    bottom: 4px;
    right: 18px;
    color: #666666;
    font-size: 11px;
    pointer-events: none;
}
`;

let area = null;

let node = document.createElement('style');
node.innerHTML = css;
document.body.appendChild(node);

// Press the "Activate calculations" button of the analysis.
// ES: Pulsar el botón «Activar cálculos» del análisis.
const runCalculations = function(ui) {
    if (ui.run === undefined || ui.run.el === undefined)
        return;
    let button = ui.run.el.querySelector('button, [role=button]') || ui.run.el;
    button.click();
};

const events = {

    creating: function(ui) {

        let $contents = ui.itemsText.el;
        $contents.style.display = 'flex';
        $contents.style.flexDirection = 'column';
        $contents.insertAdjacentHTML('beforeend', `
            <div class="isl-editor-box">
                <textarea class="isl-editor" spellcheck="false"
                    placeholder="Ho1: If I should find myself in a jam, I could think of many ways to get out of it.&#10;Ho2: Right now, I see myself as being pretty successful."></textarea>
                <div class="isl-info">Ctrl + Shift + Enter to run</div>
            </div>`);

        let $area = $contents.querySelector('.isl-editor');
        let $info = $contents.querySelector('.isl-info');
        if (navigator.platform === 'MacIntel')
            $info.textContent = '⌘ + Shift + Enter to run';

        area = $area;

        let push = () => { ui.itemsText.setValue($area.value); };

        $area.addEventListener('blur', push);
        $area.addEventListener('keydown', (event) => {
            if ((event.ctrlKey || event.metaKey) && event.shiftKey && event.key === 'Enter') {
                event.preventDefault();
                push();
                runCalculations(ui);
            }
        });
    },

    loaded: function(ui) {
        if (area === null)
            return;
        let value = ui.itemsText.value();
        area.value = (value === null || value === undefined) ? '' : value;
    }
};

module.exports = events;
