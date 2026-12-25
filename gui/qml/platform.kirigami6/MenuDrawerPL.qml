/* -*- coding: utf-8-unix -*-
 *
 * Copyright (C) 2018-2019 Rinigus, 2019 Purism SPC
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
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "."

Kirigami.GlobalDrawer {
    id: menu
    handleVisible: false

    property string         banner
    default property alias  content: menu.items
    property list<QtObject> items
    property var            pageMenu

    Component.onCompleted: {
        for (var i=0; i < items.length; i++) {
            if (items[i].isAction)
                actions.push(items[i]);
        }

        if (pageMenu) {
            for (var i=0; i < pageMenu.items.length; i++)
                actions.push(pageMenu.items[i]);
        }
    }
}
