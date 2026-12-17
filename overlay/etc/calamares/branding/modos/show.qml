/* modOS Calamares Dark Aero Slideshow */

import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation

    function nextSlide() {
        presentation.goToNextSlide();
    }

    Timer {
        id: advanceTimer
        interval: 6500
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: nextSlide()
    }

    Image {
        anchors.fill: parent
        source: "modos-installer-bg.png"
        fillMode: Image.PreserveAspectCrop
        z: -1
    }

    Slide {
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.78, 560)
            height: 280
            radius: 10
            color: "#CC161A20"
            border.color: "#262C3A"
            border.width: 1

            Column {
                anchors.centerIn: parent
                spacing: 14
                width: parent.width - 48

                Image {
                    source: "logo.png"
                    width: 96
                    height: 96
                    fillMode: Image.PreserveAspectFit
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "modOS 0.1 Xtreme"
                    color: "#e6e9ef"
                    font.pixelSize: 24
                    font.bold: true
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "Built from Multilib LFS & Gaming LFS on kernel 6.12.3-ModOS-Xtreme with native dinit init."
                    color: "#9aa5ce"
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.78, 560)
            height: 250
            radius: 10
            color: "#CC161A20"
            border.color: "#262C3A"
            border.width: 1

            Column {
                anchors.centerIn: parent
                spacing: 14
                width: parent.width - 48

                Text {
                    text: "Native 'mod' Package Management"
                    color: "#7aa2f7"
                    font.pixelSize: 22
                    font.bold: true
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "Fast C package toolchain backed by libmod.so, /var/db/mod, RSA-verified repositories, and automatic dinit service wiring."
                    color: "#e6e9ef"
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.78, 560)
            height: 250
            radius: 10
            color: "#CC161A20"
            border.color: "#262C3A"
            border.width: 1

            Column {
                anchors.centerIn: parent
                spacing: 14
                width: parent.width - 48

                Text {
                    text: "Wayland, Vulkan & Multilib Gaming Ready"
                    color: "#7aa2f7"
                    font.pixelSize: 22
                    font.bold: true
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "RediWM Wayland compositor, PipeWire audio, NVIDIA 620 open modules, Mesa Vulkan, and 32-bit multilib preconfigured."
                    color: "#e6e9ef"
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }
            }
        }
    }

    function onActivate() {
        presentation.currentSlide = 0;
    }

    function onLeave() {
    }
}
