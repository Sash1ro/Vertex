pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.animations
import qs.components
import qs.config
import qs.enums
import qs.services

Scope {
    id: scope

    property string wallpaperPath: Cache.theme.wallpaper.path
    property int configuredTransition: Cache.theme.wallpaper.transition
    property int activeTransition: pickTransition()

    readonly property var randomChoices: [WallpaperTransition.Fade, WallpaperTransition.Zoom, WallpaperTransition.Slide, WallpaperTransition.Wipe, WallpaperTransition.Blur, WallpaperTransition.Curtain, WallpaperTransition.SlideUp, WallpaperTransition.WipeDown, WallpaperTransition.Split, WallpaperTransition.Iris, WallpaperTransition.Diamond, WallpaperTransition.Diagonal, WallpaperTransition.Flip, WallpaperTransition.Drop, WallpaperTransition.Pop, WallpaperTransition.Exposure]

    function pickTransition(): int {
        if (configuredTransition !== WallpaperTransition.Random)
            return configuredTransition;
        return randomChoices[Math.floor(Math.random() * randomChoices.length)];
    }

    onWallpaperPathChanged: activeTransition = pickTransition()
    onConfiguredTransitionChanged: activeTransition = pickTransition()

    Variants {
        id: main

        model: Quickshell.screens

        delegate: ShellSurface {
            id: root

            required property ShellScreen modelData
            property bool tinted: Cache.theme.wallpaper.tinted
            property real tintAmount: tinted ? 0.8 : 0

            screen: modelData
            color: Colors.surface
            aboveWindows: false
            WlrLayershell.layer: WlrLayer.Background
            name: "background"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore

            anchors {
                left: true
                right: true
                bottom: true
                top: true
            }

            Behavior on tintAmount {
                Settle {}
            }

            Loader {
                anchors.fill: parent
                active: stage.front.status !== Image.Ready
                sourceComponent: Item {
                    anchors.fill: parent

                    Row {
                        spacing: Utils.s(Tokens.spacing.huge)
                        anchors.centerIn: parent

                        TextIcon {
                            id: loadingIcon

                            anchors.verticalCenter: parent.verticalCenter
                            size: 60
                            text: stage.back.status === Image.Error ? "broken_image" : "refresh"

                            Loading {
                                target: loadingIcon
                                running: stage.back.status === Image.Loading
                            }
                        }

                        SText {
                            anchors.verticalCenter: parent.verticalCenter
                            size: Tokens.fontSize.xxl
                            text: stage.back.status === Image.Error ? "No Wallpaper !!!" : "Loading wallpaper"
                        }
                    }
                }
            }

            Item {
                id: stage

                property string path: scope.wallpaperPath
                property WallLayer front: layerA
                property WallLayer back: layerB
                property bool animating: false

                function load(): void {
                    if (!path)
                        return;
                    if (animating)
                        settle();
                    back.source = "";
                    back.source = path;
                }

                function settle(): void {
                    front.finish();
                    back.hide();
                    back.source = "";
                    animating = false;
                }

                function reveal(): void {
                    const incoming = back;
                    const outgoing = front;
                    outgoing.z = 0;
                    incoming.z = 1;
                    front = incoming;
                    back = outgoing;
                    animating = true;
                    incoming.show(scope.activeTransition);
                }

                function done(): void {
                    animating = false;
                    back.hide();
                    back.source = "";
                }

                anchors.fill: parent
                clip: true

                layer.enabled: root.tintAmount > 0
                layer.effect: MultiEffect {
                    colorization: root.tintAmount
                    colorizationColor: Colors.primary
                }

                onPathChanged: load()
                Component.onCompleted: load()

                WallLayer {
                    id: layerA

                    targetSize: Qt.size(root.screen.width, root.screen.height)
                    onLoaded: {
                        if (stage.back === layerA)
                            stage.reveal();
                    }
                    onShown: {
                        if (stage.front === layerA)
                            stage.done();
                    }
                }

                WallLayer {
                    id: layerB

                    targetSize: Qt.size(root.screen.width, root.screen.height)
                    onLoaded: {
                        if (stage.back === layerB)
                            stage.reveal();
                    }
                    onShown: {
                        if (stage.front === layerB)
                            stage.done();
                    }
                }
            }
        }
    }
}
