'use strict';

// -----------------------------------------------------------------------------
// ItemSemanticLab
// Theoretical structure: give every factor a default name ("Factor 2", ...) when
// the user adds it, as jamovi's own CFA and EGAnetLab do.
//
// Copyright (C) 2026 Arquímedes De León Chacón Chacón
//
// This file is part of ItemSemanticLab; see the GNU General Public License
// v3.0 or later in the LICENSE file.
//
// ES: Estructura teórica: da a cada factor un nombre por defecto («Factor 2», ...)
// cuando el usuario lo agrega, como hacen el CFA de jamovi y EGAnetLab.
// -----------------------------------------------------------------------------

const events = {

    onFactorsChanged: function(ui) {
        try {
            ui.factors.applyToItems(0, (item, index) => {
                let value = item.controls[0].value();
                if ( ! value || value.trim() === '')
                    item.controls[0].setValue(_('Factor {0}').replace('{0}', index + 1));
            });
        }
        catch (e) {
            console.error('ItemSemanticLab factors', e);
        }
    }
};

module.exports = events;
