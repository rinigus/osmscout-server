/*
 * This file is part of OSM Scout Server.
 *
 * SPDX-FileCopyrightText: 2026 OSM Scout Server contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import QtQuick
import QtQuick.Dialogs

QtObject {
    id: selector

    property var callback
    property bool directory: false
    property string directoryFile: ""
    property string homePath
    property string title

    function open() {
        if (directory)
            folderDialog.open()
        else
            fileDialog.open()
    }

    function selected(url) {
        var path = String(url)
        if (path.startsWith("file://"))
            path = decodeURIComponent(path.substring(7))
        if (callback)
            callback(path)
    }

    property FileDialog fileDialog: FileDialog {
        parentWindow: app
        title: selector.title
        currentFolder: "file://" + selector.homePath
        onAccepted: selector.selected(selectedFile)
    }

    property FolderDialog folderDialog: FolderDialog {
        parentWindow: app
        title: selector.title
        currentFolder: "file://" + selector.homePath
        onAccepted: selector.selected(selectedFolder)
    }
}
