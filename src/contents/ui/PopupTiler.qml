import QtQuick
import QtQuick.Layouts
import org.kde.kwin
import org.kde.plasma.core as PlasmaCore

// Window {
PlasmaCore.Dialog {
    id: popupTiler

    property var activeScreen: null
    property var clientArea: ({width: 1, height: 1, x: 0, y: 0})
    property int tilePadding: 2
    property int borderOffset: 2
    property int activeLayoutIndex: -1
    property int activeTileIndex: -1
    property int positionX: 0
    property int positionY: 0
    property bool showAll: false
    property bool lastShowAll: false
    property var hint: null
    property bool showPopupDropHint: false
    property bool hasValidPopupDropHint: false
    property var popupDropHintX: 0
    property var popupDropHintY: 0
    property var popupDropHintWidth: 0
    property var popupDropHintHeight: 0
    property bool popupDropHintIsCenterInTile: false
    property bool sizeEstablished: false
    property var revealBox: null
    property bool revealed: false
    property bool currentlyHovered: false
    property int activeVirtualDesktopIndex: -1
    property var activeVirtualDesktopHoverTime: -1
    property bool virtualDesktopVisibilityOverride: false
    property var activeToolBarItemHoverTime: -1
    property bool activeToolBarItemToggled: false
    property bool autoTileNewWindowsActiveOnCurrentScreen: false
    // property bool shouldShowAutoTileScroll: false
    // property var scrollLeftTime: 0
    // property var scrollRightTime: 0

    // Workaround for plasma 6.6 and earlier - needed by Window and Plasma Dialog - replaced by Qt.WindowTransparentForInput in Plasma 6.7
    property bool outputOnly: true

    width: clientArea.width
    height: clientArea.height
    x: clientArea.x
    y: clientArea.y
    //flags: Qt.Popup | Qt.BypassWindowManagerHint | Qt.FramelessWindowHint
    // flags: Qt.Tool | Qt.BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
    flags: (root.config.displayAs == 0 ? 0 : Qt.Popup) | (Qt.BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowTransparentForInput)
    // color: "transparent" // Window
    visible: false
    backgroundHints: PlasmaCore.Types.NoBackground // PlasmaCore.Dialog
    // outputOnly: true // PlasmaCore.Dialog
    // type: PlasmaCore.Dialog.OnScreenDisplay
    location: PlasmaCore.Types.Desktop // PlasmaCore.Dialog

    function reset() {
        activeScreen = null;
        activeLayoutIndex = -1;
        activeTileIndex = -1;
        toolBar.activeToolBarItemIndex = -1;
        hint = null;
        showPopupDropHint = false;
        activeVirtualDesktopIndex = -1;
        activeVirtualDesktopHoverTime = -1;
        updateHintContent();
        toolBar.initToolbar();
    }

    function resetShowAll() {
        showAll = false;
        lastShowAll = false;
    }

    function startAnimations() {
        popupTiler.opacity = 0;
        showPopupTilerAnimation.start();
    }

    function updateScreen(forceUpdate = false) {
        if (forceUpdate || activeScreen != Workspace.activeScreen) {
            root.logE('updateScreen ' + Workspace.virtualScreenSize);
            if (activeScreen != Workspace.activeScreen) {
                autoTiler.updateAutoTilersInPopupTiler();
            }
            autoTiler.updateShouldShowScreenEdges();
            // shouldShowAutoTileScroll = autoTiler.shouldShowAutoTileScroll();
            activeScreen = Workspace.activeScreen;
            clientArea = Workspace.clientArea(KWin.FullScreenArea, Workspace.activeScreen, Workspace.currentDesktop);
            autoTileNewWindowsActiveOnCurrentScreen = autoTiler.isCurrentScreenDesktopAndActivityAutoTiledByDefault();

            let localCursorPos = Workspace.activeScreen.mapFromGlobal(root.getCursorPosition());

            let visibleHeight = virtualDesktopVisibilityOverride || root.config.virtualDesktopVisibility != 1 ? layouts.height : 0;

            if (root.config.popupGridAt == 0) {
                switch (root.config.horizontalAlignment) {
                    default:
                        positionX = localCursorPos.x - root.config.gridWidth / 2 - root.config.gridSpacing;
                        break;
                    case 1:
                        positionX = localCursorPos.x - layouts.width / 2;
                        break;
                    case 2:
                        positionX = localCursorPos.x - layouts.width + root.config.gridWidth / 2 + root.config.gridSpacing;
                        break;
                }

                if (visibleHeight == 0) {
                    positionY = localCursorPos.y;
                } else {
                    switch (root.config.verticalAlignment) {
                        default:
                            positionY = localCursorPos.y - root.config.gridHeight / 2 - root.config.gridSpacing;
                            break;
                        case 1:
                            positionY = localCursorPos.y - layouts.height / 2;
                            break;
                        case 2:
                            positionY = localCursorPos.y - layouts.height + root.config.gridHeight / 2 + root.config.gridSpacing;
                            break;
                    }
                }
            } else {
                switch (root.config.horizontalAlignment) {
                    default:
                        positionX = 0;
                        break;
                    case 1:
                        positionX = clientArea.width / 2 - layouts.width / 2;
                        break;
                    case 2:
                        positionX = clientArea.width - layouts.width;
                        break;
                }

                switch (root.config.verticalAlignment) {
                    default:
                        positionY = 0;
                        break;
                    case 1:
                        positionY = clientArea.height / 2 - visibleHeight / 2;
                        break;
                    case 2:
                        positionY = clientArea.height - visibleHeight;
                        break;
                }
            }

            // positionX = localCursorPos.x - layouts.width / 2;
            // positionY = localCursorPos.y - (layouts.height + popupHint.height + 2) / 2;

            let totalWidth = mainItem.toolbarEnabled && config.toolBarPosition < 2 ? mainItem.calculatedWidth : mainItem.toolbarWidth + mainItem.calculatedWidth + 2;

            if (positionX < 0) {
                positionX = 0;
            } else if (positionX + totalWidth > popupTiler.width) {
                positionX = popupTiler.width - totalWidth;
            }

            let totalHeight = visibleHeight;
            if (root.virtualDesktopVisibile) {
                if (totalHeight > 0) {
                    totalHeight += 2;
                }
                totalHeight += virtualDesktop.height;
            }
            if (root.config.showTextHint) {
                totalHeight += popupHint.height + 2;
            }

            if (mainItem.toolbarEnabled) {
                switch (config.toolBarPosition) {
                    case 0: // TOP
                    case 1: // BOTTOM
                        if (totalHeight >0) {
                            totalHeight += 2;
                        }
                        totalHeight += toolBar.height;
                        break;
                    case 2: // LEFT
                    case 3: // RIGHT
                        if (toolBar.height > totalHeight) {
                            totalHeight = toolBar.height;
                        }
                        break;
                }
            }

            if (positionY < 0) {
                positionY = 0;
            } else if (positionY + totalHeight > popupTiler.height) {
                positionY = popupTiler.height - totalHeight;
            }

            if (root.config.tilerVisibility == 3) {
                let triggerLeft = Math.max(positionX - config.revealMargin, 0);
                let triggerRight = Math.min(positionX + layouts.width + config.revealMargin, popupTiler.width);
                let triggerTop = Math.max(positionY - config.revealMargin, 0);
                let triggerBottom = Math.min(positionY + totalHeight + config.revealMargin, popupTiler.height);
                let leftTop = Workspace.activeScreen.mapToGlobal(Qt.point(triggerLeft, triggerTop));
                let rightBottom = Workspace.activeScreen.mapToGlobal(Qt.point(triggerRight, triggerBottom));
                revealBox = { left: leftTop.x, right: rightBottom.x, top: leftTop.y, bottom: rightBottom.y };
                updateRevealed(true);
            } else {
                revealBox = null;
                updateRevealed(true);
            }
        }
    }

    function getGeometry() {
        if (activeLayoutIndex >= 0 && activeTileIndex >= 0) {
            if (root.centerInTile && hasValidPopupDropHint) {
                return {
                    x: clientArea.x + popupDropHintX,
                    y: clientArea.y + popupDropHintY,
                    width: popupDropHintWidth,
                    height: popupDropHintHeight
                };
            } else if (layoutRepeater.model[activeLayoutIndex].special) {
                if (hasValidPopupDropHint && layoutRepeater.model[activeLayoutIndex].special.startsWith('SPECIAL_CUSTOM_')) {
                    return {
                        x: clientArea.x + popupDropHintX,
                        y: clientArea.y + popupDropHintY,
                        width: popupDropHintWidth,
                        height: popupDropHintHeight,
                        defaultLayouts: !showAll,
                        layoutIndex: activeLayoutIndex,
                        tileIndex: activeTileIndex
                    };
                } else {
                    return {
                        special: layoutRepeater.model[activeLayoutIndex].special,
                        specialMode: activeTileIndex
                    };
                }
            } else if (!root.centerInTile) {
                return {
                    x: clientArea.x + popupDropHintX,
                    y: clientArea.y + popupDropHintY,
                    width: popupDropHintWidth,
                    height: popupDropHintHeight,
                    defaultLayouts: !showAll,
                    layoutIndex: activeLayoutIndex,
                    tileIndex: activeTileIndex
                };
            }
        }
        return null;
    }

    function getActiveToolBarItemId() {
        if (toolBar.activeToolBarItemIndex < 0) return -1;
        return toolBar.toolBarItems[toolBar.activeToolBarItemIndex].id;
    }

    function getActiveVirtualDesktopIndex() {
        return activeVirtualDesktopIndex;
    }

    function resetVirtualDesktopOverride() {
        virtualDesktopVisibilityOverride = false;
    }

    function toggleShowAll() {
        reset();
        if (root.config.virtualDesktopVisibility == 1 && !virtualDesktopVisibilityOverride) {
            virtualDesktopVisibilityOverride = true;
        } else {
            showAll = !showAll;
            updateHintContent();
        }
    }

    function updateAndShowPopupDropHint() {
        let shouldShowPopupDropHint = false;
        let special = layoutRepeater.model[activeLayoutIndex].special;
        let geometry = null;
        switch (special) {
            case 'SPECIAL_FILL':
                if (root.currentlyMovedWindow != null) {
                    geometry = root.getFillGeometry(root.currentlyMovedWindow, activeTileIndex == 0);
                }
                break;
            case 'SPECIAL_SPLIT_VERTICAL':
                if (root.currentlyMovedWindow != null) {
                    geometry = splitAndMoveSplitted(root.currentlyMovedWindow, true, activeTileIndex == 0, false);
                }
                break;
            case 'SPECIAL_SPLIT_HORIZONTAL':
                if (root.currentlyMovedWindow != null) {
                    geometry = splitAndMoveSplitted(root.currentlyMovedWindow, false, activeTileIndex == 0, false);
                }
                break;
            case 'SPECIAL_FIT':
                if (root.currentlyMovedWindow != null) {
                    geometry = root.getFitGeometry(root.currentlyMovedWindow);
                }
                break;
            case 'SPECIAL_NO_TITLEBAR_AND_FRAME':
            case 'SPECIAL_KEEP_ABOVE':
            case 'SPECIAL_KEEP_BELOW':
            case 'SPECIAL_EMPTY':
            case 'SPECIAL_MINIMIZE':
            case 'SPECIAL_CLOSE':
            case 'SPECIAL_AUTO_TILER_TOGGLE':
                break;
            case 'SPECIAL_CUSTOM_1':
            case 'SPECIAL_CUSTOM_2':
            case 'SPECIAL_CUSTOM_3':
            case 'SPECIAL_CUSTOM_4':
            case 'SPECIAL_CUSTOM_5':
            case 'SPECIAL_CUSTOM_6':
            case 'SPECIAL_CUSTOM_7':
            case 'SPECIAL_CUSTOM_8':
            case 'SPECIAL_CUSTOM_9':
            case 'SPECIAL_AUTO_TILER_1':
            case 'SPECIAL_AUTO_TILER_2':
            case 'SPECIAL_AUTO_TILER_3':
                if (!layoutRepeater.model[activeLayoutIndex].showDropHint) {
                    break;
                }
            default:
                let layout = layoutRepeater.model[activeLayoutIndex].tiles[activeTileIndex];
                let hintWidth = layout.w == undefined ? layout.pxW : layout.w / 100 * clientArea.width;
                let hintHeight = layout.h == undefined ? layout.pxH : layout.h / 100 * clientArea.height;
                let hintX = (layout.x == undefined ? layout.pxX : layout.x / 100 * clientArea.width) - (layout.aX == undefined ? 0 : layout.aX * hintWidth / 100);
                let hintY = (layout.y == undefined ? layout.pxY : layout.y / 100 * clientArea.height) - (layout.aY == undefined ? 0 : layout.aY * hintHeight / 100);
                if (root.centerInTile) {
                    popupDropHintWidth = root.currentlyMovedWindow.width;
                    popupDropHintHeight = root.currentlyMovedWindow.height;
                    popupDropHintX = hintX + hintWidth / 2 - root.currentlyMovedWindow.width / 2;
                    popupDropHintY = hintY + hintHeight / 2 - root.currentlyMovedWindow.height / 2;
                } else {
                    popupDropHintWidth = hintWidth;
                    popupDropHintHeight = hintHeight;
                    popupDropHintX = hintX;
                    popupDropHintY = hintY;
                }
                showPopupDropHint = root.config.showTargetTileHint;
                hasValidPopupDropHint = true;
                return; // Force return to avoid hiding popup
        }
        if (geometry != null) {
            if (root.centerInTile) {
                popupDropHintX = (geometry.x - clientArea.x) + geometry.width / 2 - root.currentlyMovedWindow.width / 2;
                popupDropHintY = (geometry.y - clientArea.y) + geometry.height / 2 - root.currentlyMovedWindow.height / 2;
                popupDropHintWidth = root.currentlyMovedWindow.width;
                popupDropHintHeight = root.currentlyMovedWindow.height;
                shouldShowPopupDropHint = true;
            } else {
                popupDropHintX = geometry.x - clientArea.x;
                popupDropHintY = geometry.y - clientArea.y;
                popupDropHintWidth = geometry.width;
                popupDropHintHeight = geometry.height;
                shouldShowPopupDropHint = true;
            }
        }
        if (root.config.showTargetTileHint) {
            showPopupDropHint = shouldShowPopupDropHint;
        } else {
            showPopupDropHint = false;
        }
        hasValidPopupDropHint = shouldShowPopupDropHint;
    }

    function updateHintContent() {
        if (toolBar.activeToolBarItemIndex >= 0) {
            hasValidPopupDropHint = false;
            showPopupDropHint = false;
            var enabled = false;
            switch (toolBar.toolBarItems[toolBar.activeToolBarItemIndex].id) {
                case 'CENTER':
                    enabled = root.centerInTile;
                    break;
                case 'SHOWALL':
                    enabled = popupTiler.showAll;
                    break;
                case 'ABOVE':
                    if (root.currentlyMovedWindow) {
                        enabled = root.currentlyMovedWindow.keepAbove;
                    }
                    break;
                case 'BELOW':
                    if (root.currentlyMovedWindow) {
                        enabled = root.currentlyMovedWindow.keepBelow;
                    }
                    break;
                case 'SUGGEST':
                    enabled = root.systemSettings.showTilingSuggestions;
                    break;
                case 'MAXIMIZE':
                    enabled = root.positionAtMoveStart.maximized;
                    break;
                case 'TRUEMAX':
                    enabled = root.positionAtMoveStart.maximized && root.currentlyMovedWindow.noBorder;
                    break;
                case 'AUTO':
                    enabled = autoTileNewWindowsActiveOnCurrentScreen;
                    break;
                case 'CUSTOMLAYOUT':
                    enabled = root.systemSettings.customLayoutsSaveAsPercentages;
                    break;
            }
            if (enabled) {
                hint = toolBar.toolBarItems[toolBar.activeToolBarItemIndex].hintEnabled;
            } else {
                hint = toolBar.toolBarItems[toolBar.activeToolBarItemIndex].hint;
            }
        } else if (activeVirtualDesktopIndex >= 0) {
            hasValidPopupDropHint = false;
            showPopupDropHint = false;
            if (root.virtualDesktops[activeVirtualDesktopIndex].isAdd) {
                switch (config.virtualDesktopDropAction) {
                    case 0:
                        if (root.moveToVirtualDesktopOnDrop) {
                            // hint = '<b>Drop</b> - Switch to a new virtual desktop, and move window';
                            hint = '<b>Drop</b> - Move window to a new virtual desktop, and switch to it';
                        } else {
                            // hint = '<b>Drop</b> - Add new virtual desktop, and move window';
                            // hint = '<b>Drop</b> - Move window to a new virtual desktop without switching';
                            hint = '<b>Drop</b> - Move window to a new virtual desktop then go back to ' + root.virtualDesktopAtMoveStart.name;
                        }
                        break;
                    case 1:
                        if (root.moveToVirtualDesktopOnDrop) {
                            // hint = '<b>Drop</b> - Switch to a new virtual desktop, and maximize window';
                            hint = '<b>Drop</b> - Maximize window on a new virtual desktop, and switch to it';
                        } else {
                            // hint = '<b>Drop</b> - Add new virtual desktop, and maximize window';
                            // hint = '<b>Drop</b> - Maximize window on a new virtual desktop without switching';
                            hint = '<b>Drop</b> - Maximize window on a new virtual desktop then go back to ' + root.virtualDesktopAtMoveStart.name;
                        }
                        break;
                }
                if (root.config.hintMoveOnDrop) {
                    hint += ' (<b>' + root.config.shortcutMoveOnDrop + '</b>)';
                }
            } else {
                let virtualDesktopName = root.virtualDesktops[activeVirtualDesktopIndex].desktop.name;
                let virtualDesktopHoverChanged = activeVirtualDesktopIndex != root.virtualDesktopIndexAtMoveStart;
                switch (config.virtualDesktopDropAction) {
                    case 0:
                        if (!virtualDesktopHoverChanged) {
                            hint = '<b>Drop</b> - Cancel move';
                        } else if (root.moveToVirtualDesktopOnDrop) {
                            // hint = '<b>Hover</b> - Switch to ' + virtualDesktopName + '<br><b>Drop</b> - Move window, and switch to ' + virtualDesktopName;
                            hint = '<b>Drop</b> - Move window to ' + virtualDesktopName + ', and switch to it';
                        } else {
                            // hint = '<b>Hover</b> - Switch to ' + virtualDesktopName + '<br><b>Drop</b> - Move window to ' + virtualDesktopName;
                            // hint = '<b>Hover</b> - Switch to ' + virtualDesktopName + '<br><b>Drop</b> - Move window to ' + virtualDesktopName + ' without switching';
                            hint = '<b>Drop</b> - Move window to ' + virtualDesktopName + ' then go back to ' + root.virtualDesktopAtMoveStart.name;
                        }
                        break;
                    case 1:
                        if (!virtualDesktopHoverChanged) {
                            hint = '<b>Drop</b> - Maximize window on current virtual desktop';
                        } else if (root.moveToVirtualDesktopOnDrop) {
                            // hint = '<b>Hover</b> - Switch to ' + virtualDesktopName + '<br><b>Drop</b> - Maximize window on, and switch to ' + virtualDesktopName;
                            hint = '<b>Drop</b> - Maximize window on ' + virtualDesktopName + ', and switch to it';
                        } else {
                            // hint = '<b>Hover</b> - Switch to ' + virtualDesktopName + '<br><b>Drop</b> - Maximize window on ' + virtualDesktopName;
                            // hint = '<b>Hover</b> - Switch to ' + virtualDesktopName + '<br><b>Drop</b> - Maximize window on ' + virtualDesktopName + ' without switching';
                            hint = '<b>Drop</b> - Maximize window on ' + virtualDesktopName + ' then go back to ' + root.virtualDesktopAtMoveStart.name;
                        }
                        break;
                }
                if (virtualDesktopHoverChanged && root.config.hintMoveOnDrop) {
                    hint += ' (<b>' + root.config.shortcutMoveOnDrop + '</b>)';
                }
                if (root.currentVirtualDesktopIndex != activeVirtualDesktopIndex) {
                    hint += '<br><b>Hover</b> - Switch to ' + virtualDesktopName;
                }
            }
        } else if (!virtualDesktopVisibilityOverride && root.config.virtualDesktopVisibility == 1) {
            hint = "Show tiler (<b>" + root.config.shortcutShowAllSpan + "</b>)";
            hasValidPopupDropHint = false;
            showPopupDropHint = false;
        } else if (activeLayoutIndex >= 0 && activeTileIndex >= 0) {
            updateAndShowPopupDropHint();
            popupDropHintIsCenterInTile = root.centerInTile;
            let special = layoutRepeater.model[activeLayoutIndex].special;
            let tile = layoutRepeater.model[activeLayoutIndex].tiles[activeTileIndex];
            if (root.centerInTile && hasValidPopupDropHint) {
                hint = '<b>Center in tile</b> - will not resize the window' + (root.config.hintCenterInTile ? '<br>Toggle with <b>' + root.config.shortcutCenterInTile + '</b>' : '');
            } else if (tile.hint) {
                switch (special) {
                    case 'SPECIAL_KEEP_ABOVE':
                        hint = tile.hint + '<br>Currently <b>' + (root.currentlyMovedWindow.keepAbove ? 'Enabled' : 'Disabled') + '</b>';
                        break;
                    case 'SPECIAL_KEEP_BELOW':
                        hint = tile.hint + '<br>Currently <b>' + (root.currentlyMovedWindow.keepBelow ? 'Enabled' : 'Disabled') + '</b>';
                        break;
                    case 'SPECIAL_FILL':
                        hint = hasValidPopupDropHint ? tile.hint : '<font color="orange">⚠</font> No free space available';
                        break;
                    case 'SPECIAL_SPLIT_HORIZONTAL':
                    case 'SPECIAL_SPLIT_VERTICAL':
                        hint = hasValidPopupDropHint ? tile.hint : '<font color="orange">⚠</font> No window available for splitting';
                        break;
                    case 'SPECIAL_AUTO_TILER_TOGGLE':
                        hint = root.currentlyMovedWindow.mt_auto == undefined ? '<b>Enable</b> auto-tiling for this window' : '<b>Disable</b> auto-tiling for this window';
                        break;
                    default:
                        hint = tile.hint;
                        break;
                }
            } else if (layoutRepeater.model[activeLayoutIndex].showDropHint == true && layoutRepeater.model[activeLayoutIndex].special.startsWith('SPECIAL_AUTO_TILER_') && tile.t != '*') {
                hint = 'Auto-tile in this tile<br>Cycle auto-tiled windows with Ctrl+Alt+Left or Right';
            } else if (root.virtualDesktopChangedSinceMoveStart) {
                if (root.moveToVirtualDesktopOnTile) {
                    hint = 'Tile window on current virtual dekstop';
                } else {
                    hint = 'Tile window on ' + Workspace.currentDesktop.name + ' then go back to ' + root.virtualDesktopAtMoveStart.name;
                }
                if (root.config.hintMoveOnDrop) {
                    hint += ' (<b>' + root.config.shortcutMoveOnDrop + '</b>)';
                }
            } else if ((root.config.showSizeHint || root.config.showPositionHint) && !special) {
                hint = '';

                if (root.config.showPositionHint) {
                    if (root.config.showPositionHintInPixels) {
                        hint += 'X: <b>' + Math.round(popupDropHintX) + '</b> Y: <b>' + Math.round(popupDropHintY) + '</b>';
                    } else {
                        hint += 'X: <b>' + Math.round(100 * popupDropHintX / clientArea.width) + '</b>% Y: <b>' + Math.round(100 * popupDropHintY / clientArea.height) + '</b>%';
                    }
                }
                if (root.config.showSizeHint) {
                    if (hint.length > 0) {
                        hint += '<br>';
                    }
                    if (root.config.showSizeHintInPixels) {
                        hint += 'W: <b>' + Math.round(popupDropHintWidth) + '</b> H: <b>' + Math.round(popupDropHintHeight) + '</b>';
                    } else {
                        hint += 'W: <b>' + Math.round(100 * popupDropHintWidth / clientArea.width) + '</b>% H: <b>' + Math.round(100 * popupDropHintHeight / clientArea.height) + '</b>%';
                    }
                }
            } else {
                hint = null;
            }
        } else {
            hasValidPopupDropHint = false;
            showPopupDropHint = false;
            hint = null;
        }

        if (hint == null) {
            let defaultHint = "";
            let hasShortcutHint = false;

            if (root.config.showHintHint) {
                defaultHint += (defaultHint.length > 0 ? " " : "") + "Configure tiler visibility and these hints in settings.<br>";
            }
            if (root.config.hintShowAllSpan) {
                defaultHint += (hasShortcutHint ? " - " : "") + (showAll ? "Show default (<b>" + root.config.shortcutShowAllSpan + "</b>)" : "Show all (<b>" + root.config.shortcutShowAllSpan + "</b>)");
                hasShortcutHint = true;
            }
            if (root.config.hintVisibility) {
                defaultHint += (hasShortcutHint ? " - " : "") + "Visibility (<b>" + root.config.shortcutVisibility + "</b>)";
                hasShortcutHint = true;
            }
            if (root.config.hintChangeMode) {
                defaultHint += (hasShortcutHint ? " - " : "") + "Mode (<b>" + root.config.shortcutChangeMode + "</b>)";
                hasShortcutHint = true;
            }
            if (root.config.hintInputType) {
                defaultHint += (hasShortcutHint ? " - " : "") + "Input type (<b>" + root.config.shortcutInputType + "</b>)";
                hasShortcutHint = true;
            }
            if (root.config.hintCenterInTile) {
                defaultHint += (hasShortcutHint ? " - " : "") + "Center in tile (<b>" + root.config.shortcutCenterInTile + "</b>)";
                hasShortcutHint = true;
            }
            if (root.config.hintToggleTilingSuggestions) {
                defaultHint += (hasShortcutHint ? " - " : "") + "Suggestions: <b>" + (settings.showTilingSuggestions ? "Enabled": "Disabled") + "</b> (<b>" + root.config.shortcutToggleTilingSuggestions + "</b>)";
                hasShortcutHint = true;
            }

            if (defaultHint.length > 0) {
                hint = defaultHint;
            }
        }

        if (root.useAutoTilerPreview) {
            if (root.validAutoTilerPreview) {
                hint = 'Valid auto tile configuration - good job! :)';
            } else {
                hint = '<font color="orange">⚠</font> <b>WARNING</b> <font color="orange">⚠</font> INVALID AUTO TILE CONFIGURATION';
            }
        }
    }

    function updateRevealed(forceUpdate = false) {
        var updatedRevealed;
        if (revealBox == null) {
            updatedRevealed = true;
        } else {
            let x = root.getCursorPosition().x;
            let y = root.getCursorPosition().y;
            updatedRevealed = revealBox.left <= x && revealBox.right >= x && revealBox.top <= y && revealBox.bottom >= y;
        }

        if (forceUpdate || updatedRevealed != revealed) {
            revealed = updatedRevealed;
            root.updateWindowVisibility();
        }
    }

    Item {
        id: mainItem
        width: popupTiler.width
        height: popupTiler.height
        visible: revealed

        property var calculatedWidth: Math.max(toolBar.fullWidth + layoutGrid.columnSpacing * 2, Math.max(virtualDesktopLayout.implicitWidth + layoutGrid.columnSpacing * 2, layoutGrid.implicitWidth + layoutGrid.columnSpacing * 2))
        property var toolbarWidth: config.toolBarPosition < 2 ? calculatedWidth : toolBar.fullWidth + layoutGrid.columnSpacing * 2

        property bool toolbarEnabled: config.toolBarEnabled
        property var toolbarHeight: toolbarEnabled ? toolBar.height + 2 : 0
        property var toolbarXOffset: toolbarEnabled && config.toolBarPosition == 3 ? layouts.width + 2 : 0
        property var toolbarYOffset: toolbarEnabled && config.toolBarPosition == 1 && layouts.visible ? layouts.height + 2 : 0
        property var toolbarOtherXOffset: toolbarEnabled && config.toolBarPosition == 2 ? toolbarWidth + 2 : 0
        property var toolbarLayoutsYOffset: toolbarEnabled && config.toolBarPosition == 0 ? toolbarHeight : 0
        property var toolbarVirtualDekstopsYOffset: toolbarEnabled && config.toolBarPosition == 1 ? toolbarHeight : 0

        SequentialAnimation {
            id: showPopupTilerAnimation
            running: false

            NumberAnimation {
                target: popupTiler;
                property: "opacity";
                from: 0;
                to: 0;
                duration: 32;
            }

            NumberAnimation {
                target: popupTiler;
                property: "opacity";
                from: 1;
                to: 1;
                duration: 1;
            }

            onFinished: {
                root.updateWindowVisibility();
            }
        }

        Colors {
            id: colors
        }

        Rectangle {
            id: popupDropHint
            anchors.left: parent.left
            anchors.leftMargin: popupDropHintX
            anchors.top: parent.top
            anchors.topMargin: popupDropHintY
            width: popupDropHintWidth
            height: popupDropHintHeight
            border.color: colors.tileBorderColor
            border.width: 2
            color: "transparent"
            radius: 12
            visible: showPopupDropHint

            Rectangle {
                anchors.fill: parent
                color: colors.hintBackgroundColor
                radius: 12
            }
        }

        ToolBar {
            id: toolBar

            width: mainItem.toolbarWidth
            height: toolBar.fullHeight + layoutGrid.rowSpacing * 2

            anchors.left: parent.left
            anchors.leftMargin: positionX + mainItem.toolbarXOffset
            anchors.top: parent.top
            anchors.topMargin: positionY + mainItem.toolbarYOffset

            visible: mainItem.toolbarEnabled
        }

        Rectangle {
            id: layouts
            width: mainItem.calculatedWidth
            height: layoutGrid.implicitHeight + layoutGrid.rowSpacing * 2
            color: root.config.gridTilerOpacity != 1 ? Qt.alpha(colors.backgroundColor, root.config.gridTilerOpacity) : colors.backgroundColor
            border.color: colors.borderColor
            border.width: 1
            radius: 8
            visible: virtualDesktopVisibilityOverride || root.config.virtualDesktopVisibility != 1

            anchors.left: parent.left
            anchors.leftMargin: positionX + mainItem.toolbarOtherXOffset
            anchors.top: parent.top
            anchors.topMargin: positionY + mainItem.toolbarLayoutsYOffset

            GridLayout {
                id: layoutGrid
                columns: showAll ? root.config.gridAllColumns : root.config.gridColumns
                columnSpacing: root.config.gridSpacing
                rowSpacing: root.config.gridSpacing
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: parent.horizontalCenter
                uniformCellWidths: true
                uniformCellHeights: true

                Repeater {
                    id: layoutRepeater
                    model: showAll ? root.popupGridAllLayouts : root.popupGridLayouts

                    Rectangle {
                        id: tiles
                        width: root.config.gridWidth
                        height: root.config.gridHeight
                        color: "transparent"
                        border.color: modelData.showDropHint ? colors.tileBorderColor : colors.borderColor
                        border.width: 1
                        radius: 8
                        clip: modelData.clip == true

                        property bool layoutActive: activeLayoutIndex == index

                        Repeater {
                            id: tileRepeater
                            model: modelData.tiles

                            Item {
                                id: tile

                                property bool tileActive: activeTileIndex == index
                                property bool tileDisabled: modelData.d ? true : false

                                width: (modelData.w == undefined ? modelData.pxW / clientArea.width : modelData.w / 100) * (tiles.width - borderOffset * 2)
                                height: (modelData.h == undefined ? modelData.pxH / clientArea.height : modelData.h / 100) * (tiles.height - borderOffset * 2)
                                x: (modelData.x == undefined ? modelData.pxX / clientArea.width : modelData.x / 100) * (tiles.width - borderOffset * 2) + borderOffset - (modelData.aX == undefined ? 0 : modelData.aX * width / 100)
                                y: (modelData.y == undefined ? modelData.pxY / clientArea.height : modelData.y / 100) * (tiles.height - borderOffset * 2) + borderOffset - (modelData.aY == undefined ? 0 : modelData.aY * height / 100)

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: tilePadding
                                    border.color: colors.tileBorderColor
                                    border.width: 1
                                    // color: "#152030"
                                    color: "transparent"
                                    radius: 6
                                    opacity: tileDisabled ? 0.3 : 1

                                    Rectangle {
                                        anchors.fill: parent
                                        color: layoutActive && tileActive ? colors.tileBackgroundColorActive : colors.tileBackgroundColor
                                        radius: 6
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        color: colors.textColor
                                        textFormat: Text.StyledText
                                        // ⸰ ·
                                        text: root.centerInTile && layoutActive && tileActive && hasValidPopupDropHint ? "⸰" : (modelData.t && modelData.t.length > 0 ? modelData.t : "")
                                        font.pixelSize: 14
                                        font.family: "Noto Sans"
                                        horizontalAlignment: Text.AlignHCenter
                                        visible: root.centerInTile && layoutActive && tileActive && hasValidPopupDropHint ? true : (modelData.t ? modelData.t : false)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Rectangle {
        //     id: autoTilerScrollLeft

        //     width: 34 + layoutGrid.columnSpacing * 2
        //     height: 34 + layoutGrid.columnSpacing * 2
        //     color: root.config.gridTilerOpacity != 1 ? Qt.alpha(colors.backgroundColor, root.config.gridTilerOpacity) : colors.backgroundColor
        //     border.color: colors.borderColor
        //     border.width: 1
        //     radius: 8
        //     visible: layouts.visible
        //     anchors.verticalCenter: layouts.verticalCenter
        //     anchors.right: layouts.left
        //     anchors.rightMargin: 2


        //     Text {
        //         anchors.centerIn: parent
        //         color: colors.textColor
        //         textFormat: Text.StyledText
        //         text: "◀"
        //         font.pixelSize: 14
        //         font.family: "Noto Sans"
        //         horizontalAlignment: Text.AlignHCenter
        //     }
        // }

        // Rectangle {
        //     id: autoTilerScrollRight

        //     width: 34 + layoutGrid.columnSpacing * 2
        //     height: 34 + layoutGrid.columnSpacing * 2
        //     color: root.config.gridTilerOpacity != 1 ? Qt.alpha(colors.backgroundColor, root.config.gridTilerOpacity) : colors.backgroundColor
        //     border.color: colors.borderColor
        //     border.width: 1
        //     radius: 8
        //     visible: layouts.visible
        //     anchors.verticalCenter: layouts.verticalCenter
        //     anchors.left: layouts.right
        //     anchors.leftMargin: 2


        //     Text {
        //         anchors.centerIn: parent
        //         color: colors.textColor
        //         textFormat: Text.StyledText
        //         text: "▶"
        //         font.pixelSize: 14
        //         font.family: "Noto Sans"
        //         horizontalAlignment: Text.AlignHCenter
        //     }
        // }

        Rectangle {
            id: virtualDesktop
            width: mainItem.calculatedWidth
            height: virtualDesktopLayout.implicitHeight + layoutGrid.rowSpacing * 2
            color: root.config.gridTilerOpacity != 1 ? Qt.alpha(colors.backgroundColor, root.config.gridTilerOpacity) : colors.backgroundColor
            border.color: colors.borderColor
            border.width: 1
            radius: 8
            visible: root.virtualDesktopVisibile

            anchors.left: parent.left
            anchors.leftMargin: positionX + mainItem.toolbarOtherXOffset
            anchors.top: layouts.visible ? layouts.bottom : parent.top
            anchors.topMargin: (layouts.visible ? 2 : positionY) + mainItem.toolbarVirtualDekstopsYOffset

            GridLayout {
                id: virtualDesktopLayout
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: parent.horizontalCenter
                rowSpacing: 1
                columnSpacing: 1
                columns: layoutGrid.implicitWidth / 35

                Repeater {
                    id: virtualDesktopRepeater
                    model: root.virtualDesktops

                    Item {
                        id: virtualDesktopItem

                        property bool currentVirtualDesktop: root.currentVirtualDesktopIndex == index
                        property bool activeVirtualDesktop: activeVirtualDesktopIndex == index

                        width: 34
                        height: 34

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: tilePadding
                            border.color: colors.tileBorderColor
                            border.width: 1
                            color: "transparent"
                            radius: 6

                            Rectangle {
                                anchors.fill: parent
                                color: activeVirtualDesktop ? colors.tileBackgroundColorActive : colors.tileBackgroundColor
                                radius: 6
                            }

                            Text {
                                anchors.centerIn: parent
                                color: colors.textColor
                                textFormat: Text.StyledText
                                text: modelData.isAdd ? "+" : "⸰"
                                font.pixelSize: 14
                                font.family: "Noto Sans"
                                horizontalAlignment: Text.AlignHCenter
                                visible: modelData.isAdd || currentVirtualDesktop
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: popupHint
            width: mainItem.calculatedWidth
            height: popupHintText.implicitHeight + layoutGrid.rowSpacing * 2
            color: root.config.gridTilerOpacity != 1 ? Qt.alpha(colors.backgroundColor, root.config.gridTilerOpacity) : colors.backgroundColor
            border.color: colors.borderColor
            border.width: 1
            radius: 8
            visible: root.config.showTextHint && hint != null

            anchors.left: parent.left
            anchors.leftMargin: positionX + mainItem.toolbarOtherXOffset
            anchors.top: virtualDesktop.visible ? virtualDesktop.bottom : layouts.bottom
            anchors.topMargin: 2

            Text {
                id: popupHintText
                width: parent.width - 4
                anchors.centerIn: parent
                color: colors.textColor
                textFormat: Text.StyledText
                text: hint != null ? hint : ""
                font.pixelSize: 12
                font.family: "Noto Sans"
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }

        Rectangle {
            id: popupWindowCursor
            anchors.left: parent.left
            anchors.leftMargin: root.getCursorPosition().x - clientArea.x - 6
            anchors.top: parent.top
            anchors.topMargin: root.getCursorPosition().y - clientArea.y - 6
            width: 12
            height: 12
            border.color: colors.tileBorderColor
            border.width: 2
            color: colors.tileBackgroundColorActive
            radius: 6
            visible: !root.useMouseCursor

            Rectangle {
                anchors.centerIn: parent
                width: 2
                height: 2
                color: colors.textColor
                radius: 1
                opacity: 0.8
            }
        }

        Timer {
            interval: 1
            repeat: false
            running: popupTiler.visible && !sizeEstablished
            onTriggered: {
                sizeEstablished = true;
                updateScreen(true);
            }
        }

        Timer {
            interval: root.config.popupGridPollingRate
            repeat: true
            running: popupTiler.visible
            onTriggered: {
                let forceUpdate = lastShowAll != showAll;

                if (forceUpdate) {
                    if (showAll) {
                        lastShowAll = true;
                    } else {
                        lastShowAll = false;
                    }
                }
                updateScreen(forceUpdate);

                updateRevealed();

                let x = root.getCursorPosition().x;
                let y = root.getCursorPosition().y;
                let layoutIndex = -1;
                let tileIndex = -1;
                let virtualDesktopIndex = -1;
                let toolBarItemIndex = -1;
                let hoverDetected = false;

                if (root.config.windowVisibility == 2) {
                    var updatedHovered;
                    let layoutsPosition = layouts.mapToGlobal(Qt.point(0, 0));
                    let visibleHeight = (layouts.visible ? layouts.height : 0) + (virtualDesktop.visible ? virtualDesktop.height : 0) + (layouts.visible && virtualDesktop.visible ? 2 : 0)
                    if (layoutsPosition.x <= x && layoutsPosition.x + layouts.width >= x && layoutsPosition.y <= y && layoutsPosition.y + visibleHeight >= y) {
                        updatedHovered = true;
                    } else {
                        updatedHovered = false;
                    }
                    if (updatedHovered != currentlyHovered) {
                        currentlyHovered = updatedHovered;
                        root.updateWindowVisibility();
                    }
                }

                if (layouts.visible) {
                    for (let i = 0; i < layoutRepeater.count; i++) {
                        let currentLayout = layoutRepeater.itemAt(i);
                        let currentLayoutPosition = currentLayout.mapToGlobal(Qt.point(0, 0));

                        if (currentLayoutPosition.x <= x && currentLayoutPosition.x + currentLayout.width >= x && currentLayoutPosition.y <= y && currentLayoutPosition.y + currentLayout.height >= y) {
                            hoverDetected = true;
                            layoutIndex = i;
                            // if (layoutRepeater.model[layoutIndex].special) {
                            //     tileIndex = 0;
                            // } else {
                                //for (let j = 0; j < currentLayout.children.length; j++) {
                                for (let j = currentLayout.children.length - 1; j >= 0; j--) {
                                    let currentTile = currentLayout.children[j];
                                    // if (currentTile.tileDisabled) {
                                    //     continue;
                                    // }
                                    let currentTilePosition = currentTile.mapToGlobal(Qt.point(0, 0));
                                    if (currentTilePosition.x <= x && currentTilePosition.x + currentTile.width >= x && currentTilePosition.y <= y && currentTilePosition.y + currentTile.height >= y) {
                                        tileIndex = j;
                                        break;
                                    }
                                }
                            // }
                            break;
                        }
                    }
                }

                if (!hoverDetected && root.virtualDesktopVisibile) {
                    for (let i = 0; i < virtualDesktopRepeater.count; i++) {
                        let currentVirtualDesktop = virtualDesktopRepeater.itemAt(i);
                        let currentVirtualDesktopPosition = currentVirtualDesktop.mapToGlobal(Qt.point(0, 0));
                        if (currentVirtualDesktopPosition.x <= x && currentVirtualDesktopPosition.x + currentVirtualDesktop.width >= x && currentVirtualDesktopPosition.y <= y && currentVirtualDesktopPosition.y + currentVirtualDesktop.height >= y) {
                            virtualDesktopIndex = i;
                            hoverDetected = true;
                            break;
                        }
                    }
                }

                let switchVirtualDesktop = virtualDesktopIndex != -1 && !root.virtualDesktops[virtualDesktopIndex].isAdd && virtualDesktopIndex != root.currentVirtualDesktopIndex;
                if (activeVirtualDesktopIndex != virtualDesktopIndex) {
                    activeVirtualDesktopIndex = virtualDesktopIndex;
                    if (switchVirtualDesktop) {
                        if (config.virtualDesktopHoverTime == 0) {
                            autoTiler.virtualDesktopAboutToChange(); // Notify to remove window from current virtual desktop auto-tiler
                            Workspace.currentDesktop = root.virtualDesktops[activeVirtualDesktopIndex].desktop;
                        } else {
                            activeVirtualDesktopHoverTime = Date.now();
                        }
                    }
                    updateHintContent();
                } else if (switchVirtualDesktop && config.virtualDesktopHoverTime > 0 && Date.now() - activeVirtualDesktopHoverTime > config.virtualDesktopHoverTime) {
                    autoTiler.virtualDesktopAboutToChange(); // Notify to remove window from current virtual desktop auto-tiler
                    Workspace.currentDesktop = root.virtualDesktops[activeVirtualDesktopIndex].desktop;
                    updateHintContent();
                }

                if (!hoverDetected) {
                    toolBarItemIndex = toolBar.findActive(x, y);
                }

                if (toolBar.activeToolBarItemIndex != toolBarItemIndex) {
                    toolBar.activeToolBarItemIndex = toolBarItemIndex;
                    if (toolBar.activeHasHoverAction()) {
                        activeToolBarItemHoverTime = Date.now();
                        activeToolBarItemToggled = false;
                    }
                    updateHintContent();
                } else if (!activeToolBarItemToggled && toolBar.activeHasHoverAction() && Date.now() - activeToolBarItemHoverTime > config.toolBarHoverTime) {
                    activeToolBarItemToggled = true;
                    switch (toolBar.toolBarItems[toolBar.activeToolBarItemIndex].id) {
                        case 'CENTER':
                            root.centerInTile = !root.centerInTile;
                            break;
                        case 'SHOWALL':
                            toggleShowAll();
                            break;
                        case 'HIDE':
                            root.hideTiler();
                            break;
                        case 'SUGGEST':
                            root.systemSettings.showTilingSuggestions = !root.systemSettings.showTilingSuggestions;
                            break;
                        case 'CUSTOMLAYOUT':
                            root.systemSettings.customLayoutsSaveAsPercentages = !root.systemSettings.customLayoutsSaveAsPercentages;
                            break;
                    }
                    updateHintContent();
                }

                // if (layoutIndex == -1) {
                //     let leftScroll = autoTilerScrollLeft.mapToGlobal(Qt.point(0, 0));
                //     let rightScroll = autoTilerScrollRight.mapToGlobal(Qt.point(0, 0));
                //     if (leftScroll.x <= x && leftScroll.x + autoTilerScrollLeft.width >= x && leftScroll.y <= y && leftScroll.y + autoTilerScrollLeft.height >= y) {
                //         logDev('HOVERING LEFT!!!!');
                //         let timeNow = Date.now();
                //         if (scrollLeftTime == 0) {
                //             scrollLeftTime = timeNow + 1000;
                //         } else if (timeNow >= scrollLeftTime) {
                //             autoTiler.modifyPrimaryIndex(-1);
                //             scrollLeftTime = timeNow + 1000;
                //         }
                //     } else if (rightScroll.x <= x && rightScroll.x + autoTilerScrollRight.width >= x && rightScroll.y <= y && rightScroll.y + autoTilerScrollRight.height >= y) {
                //         logDev('HOVERING RIGHT!!!!');
                //         let timeNow = Date.now();
                //         if (scrollLeftTime == 0) {
                //             scrollLeftTime = timeNow + 1000;
                //         } else if (timeNow >= scrollLeftTime) {
                //             autoTiler.modifyPrimaryIndex(-1);
                //             scrollLeftTime = timeNow + 1000;
                //         }
                //     } else {
                //         scrollLeftTime = 0;
                //         scrollRightTime = 0;
                //     }
                // } else {
                //     scrollLeftTime = 0;
                //     scrollRightTime = 0;
                // }

                // TODO: Add support for negative values (-)
                // TODO: Span more than 1 layout if x < 0 || y < 0 || w > 100 || h > 100 to support SPECIAL_EMPTY
                if (layoutIndex != activeLayoutIndex || tileIndex != activeTileIndex) {
                    activeLayoutIndex = layoutIndex;
                    activeTileIndex = tileIndex;
                    updateHintContent();
                } else if (popupDropHintIsCenterInTile != root.centerInTile && activeLayoutIndex >= 0 && activeTileIndex >= 0) {
                    updateHintContent();
                    popupDropHintIsCenterInTile = root.centerInTile;
                }
            }
        }
    }
}