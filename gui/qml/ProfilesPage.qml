/*
 * Copyright (C) 2016-2019 Rinigus https://github.com/rinigus
 *                    2019 Purism SPC
 *
 * This file is part of OSM Scout Server.
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import QtQuick 2.0
import "."
import "platform"

DialogPL {
    id: dialog
    canAccept: manager.ready
    title: qsTr("Profile")

    Column {
        id: column

        width: dialog.width
        spacing: styler.themePaddingLarge

        ListItemLabel {
            font.pixelSize: styler.themeFontSizeMedium
            text: qsTr("Profiles simplify the selection of services and downloaded datasets.<br><br>" +
                       "Please select a profile."
                       )
        }

        ComboBoxPL {
            id: profileSelection
            enabled: manager.ready
            label: qsTr("Profile")
            model: settings.availableProfiles()
            Component.onCompleted: {
                currentIndex = settings.currentProfile();
            }
        }

        ListItemLabel {
            font.pixelSize: styler.themeFontSizeMedium
            text: qsTr("The <i>Default</i> profile provides <i>Mapbox GL</i> vector tiles, " +
                       "uses <i>Geocoder-NLP</i> to search for locations, " +
                       "and uses <i>Valhalla</i> to calculate routes. " +
                       "This profile is recommended for map clients.<br><br>" +

                       "With the <i>Custom</i> profile, select the datasets for vector tiles, " +
                       "search, and routing in Map Manager storage settings. " +
                       "Disabling a dataset also disables the corresponding service." )
        }

        ListItemLabel {
            font.pixelSize: styler.themeFontSizeMedium
            text: qsTr("Some profiles may be unavailable depending on how OSM Scout Server was packaged.")
        }
    }

    onAccepted: {
        if (manager.ready)
            settings.setCurrentProfile(profileSelection.currentIndex)
    }
}
