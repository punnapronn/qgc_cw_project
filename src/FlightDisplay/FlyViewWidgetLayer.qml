/****************************************************************************
 *
 * (c) 2009-2020 QGROUNDCONTROL PROJECT <http://www.qgroundcontrol.org>
 *
 * QGroundControl is licensed according to the terms in the file
 * COPYING.md in the root of the source code directory.
 *
 ****************************************************************************/

import QtQuick                  2.12
import QtQuick.Controls         2.4
import QtQuick.Dialogs          1.3
import QtQuick.Layouts          1.12

import QtLocation               5.3
import QtPositioning            5.3
import QtQuick.Window           2.2
import QtQml.Models             2.1

import QGroundControl               1.0
import QGroundControl.Controls      1.0
import QGroundControl.Airspace      1.0
import QGroundControl.Airmap        1.0
import QGroundControl.Controllers   1.0
import QGroundControl.Controls      1.0
import QGroundControl.FactSystem    1.0
//new add 3
//import QGroundControl.FactControls          1.0

import QGroundControl.FlightDisplay 1.0
import QGroundControl.FlightMap     1.0
import QGroundControl.Palette       1.0
import QGroundControl.ScreenTools   1.0
import QGroundControl.Vehicle       1.0

import QtQuick.Controls         2.15
import QtQml 2.15
import QGCCwQml.QGCCwGimbalController 1.0

// This is the ui overlay layer for the widgets/tools for Fly View
Item {
    id: _root

    property var    parentToolInsets
    property var    totalToolInsets:        _totalToolInsets
    property var    mapControl

    property var    _activeVehicle:         QGroundControl.multiVehicleManager.activeVehicle
    property var    _planMasterController:  globals.planMasterControllerFlyView
    property var    _missionController:     _planMasterController.missionController
    property var    _geoFenceController:    _planMasterController.geoFenceController
    property var    _rallyPointController:  _planMasterController.rallyPointController
    property var    _guidedController:      globals.guidedControllerFlyView
    property real   _margins:               ScreenTools.defaultFontPixelWidth / 2
    property real   _toolsMargin:           ScreenTools.defaultFontPixelWidth * 0.75
    property rect   _centerViewport:        Qt.rect(0, 0, width, height)
    property real   _rightPanelWidth:       ScreenTools.defaultFontPixelWidth * 30

    property int lastState:0
    property real deadZone: circleRect.height * 1.1 // 添加死区避免中间区域误触发

    property bool isVisibleBtn :  true

    property alias _toolStripWidth: toolStrip.width

    QGCToolInsets {
        id:                     _totalToolInsets
        leftEdgeTopInset:       toolStrip.leftInset
        leftEdgeCenterInset:    toolStrip.leftInset
        leftEdgeBottomInset:    parentToolInsets.leftEdgeBottomInset
        rightEdgeTopInset:      parentToolInsets.rightEdgeTopInset
        rightEdgeCenterInset:   parentToolInsets.rightEdgeCenterInset
        rightEdgeBottomInset:   parentToolInsets.rightEdgeBottomInset
        topEdgeLeftInset:       parentToolInsets.topEdgeLeftInset
        topEdgeCenterInset:     parentToolInsets.topEdgeCenterInset
        topEdgeRightInset:      parentToolInsets.topEdgeRightInset
        bottomEdgeLeftInset:    parentToolInsets.bottomEdgeLeftInset
        bottomEdgeCenterInset:  mapScale.centerInset
        bottomEdgeRightInset:   0
    }

    FlyViewMissionCompleteDialog {
        missionController:      _missionController
        geoFenceController:     _geoFenceController
        rallyPointController:   _rallyPointController
    }

    Row {
        id:                 multiVehiclePanelSelector
        anchors.margins:    _toolsMargin
        anchors.top:        parent.top
        anchors.right:      parent.right
        width:              _rightPanelWidth
        spacing:            ScreenTools.defaultFontPixelWidth
        visible:            QGroundControl.multiVehicleManager.vehicles.count > 1 && QGroundControl.corePlugin.options.flyView.showMultiVehicleList

        property bool showSingleVehiclePanel:  !visible || singleVehicleRadio.checked

        QGCMapPalette { id: mapPal; lightColors: true }

        QGCRadioButton {
            id:             singleVehicleRadio
            text:           qsTr("Single")
            checked:        true
            textColor:      mapPal.text
        }

        QGCRadioButton {
            text:           qsTr("Multi-Vehicle")
            textColor:      mapPal.text
        }
    }

    MultiVehicleList {
        anchors.margins:    _toolsMargin
        anchors.top:        multiVehiclePanelSelector.bottom
        anchors.right:      parent.right
        width:              _rightPanelWidth
        height:             parent.height - y - _toolsMargin
        visible:            !multiVehiclePanelSelector.showSingleVehiclePanel
    }

    FlyViewInstrumentPanel {
        id:                         instrumentPanel
        anchors.margins:            _toolsMargin
        anchors.top:                multiVehiclePanelSelector.visible ? multiVehiclePanelSelector.bottom : parent.top
        anchors.right:              parent.right
        width:                      _rightPanelWidth
        spacing:                    _toolsMargin
        //visible:                    QGroundControl.corePlugin.options.flyView.showInstrumentPanel && multiVehiclePanelSelector.showSingleVehiclePanel
        availableHeight:            parent.height - y - _toolsMargin
        anchors.rightMargin: ScreenTools.isMobile ? -_rightPanelWidth/4 : ScreenTools.defaultFontPixelWidth
        property real rightInset: visible ? parent.width - x : 0
        visible: _mainWindowIsMap //edit

    }

    PhotoVideoControl {
        id:                     photoVideoControl
        anchors.margins:        _toolsMargin
        anchors.right:          parent.right
//        width:                  _rightPanelWidth
        z: QGroundControl.zOrderTopMost
        width:_rightPanelWidth/2.3
        state:                  _verticalCenter ? "verticalCenter" : "topAnchor"
        states: [
            State {
                name: "verticalCenter"
                AnchorChanges {
                    target:                 photoVideoControl
                    anchors.top:            undefined
                    anchors.verticalCenter: _root.verticalCenter
                }
            },
            State {
                name: "topAnchor"
                AnchorChanges {
                    target:                 photoVideoControl
                    anchors.verticalCenter: undefined
                    anchors.top:            instrumentPanel.bottom
                }
            }
        ]

        property bool _verticalCenter: !QGroundControl.settingsManager.flyViewSettings.alternateInstrumentPanel.rawValue
    }

//    Rectangle{
//        id:photoVideoControlBox
//        width: ScreenTools.isMobile ? ScreenTools.defaultFontPixelWidth *6.2 : ScreenTools.defaultFontPixelWidth *5.2
//        height: ScreenTools.defaultFontPixelWidth*12.6
//        anchors.right: parent.right
//        anchors.rightMargin:  ScreenTools.isMobile ? ScreenTools.defaultFontPixelWidth * 15 : ScreenTools.defaultFontPixelWidth * 20
//        anchors.bottom: parent.bottom
//        anchors.bottomMargin: ScreenTools.isMobile ?  ScreenTools.defaultFontPixelWidth * 2 : ScreenTools.defaultFontPixelWidth * 6
//        z: QGroundControl.zOrderTopMost
//        color: ScreenTools.isMobile ? Qt.rgba(1,1,1,0.4) : Qt.rgba(0,0,0,0.35)

//        Column {
//            Rectangle{
//                width: photoVideoControlBox.width
//                height: photoVideoControlBox.height/3
//                color: "transparent"
//                Image {
//                    id:vRecord
//                    source: (QGCCwGimbalController.btnState & 0x00000100) ? "qrc:/qml/QGCCwGimbal/Controls/VideoRecordActive.png" : "qrc:/qml/QGCCwGimbal/Controls/VideoRecord.png"
//                    sourceSize.width: ScreenTools.defaultFontPixelHeight*1.4
//                    anchors.centerIn: parent
//                }
//                MouseArea{
//                    anchors.fill: parent
//                    cursorShape: "PointingHandCursor"
////                    onPressed: {
////                        vRecord.source = "qrc:/qml/QGCCwGimbal/Controls/VideoRecordActive.png"
////                        txtCont.color = "#ff0000"

////                    }
////                    onReleased: {
////                        vRecord.source = "qrc:/qml/QGCCwGimbal/Controls/VideoRecord.png"
////                        txtCont.color = qgcPal.text
////                        if(!(QGCCwGimbalController.btnState & 0x00000100)){

////                        }
////                    }

//                    onClicked: {

//                        QGCCwGimbalController.takeRecording();
////                        if( txtCont.color == "#ff0000"){
////                            vRecord.source = "qrc:/qml/QGCCwGimbal/Controls/VideoRecord.png"
////                            txtCont.color = qgcPal.text

////                        }else{
////                            vRecord.source = "qrc:/qml/QGCCwGimbal/Controls/VideoRecordActive.png"
////                            txtCont.color = "#ff0000"
////                        }
//                    }
//                }
//            }

//            Rectangle{
//                width:  photoVideoControlBox.width
//                height: photoVideoControlBox.height/3
//                color: "transparent"
//                Text {
//                   id:txtCont
//                   text: "REC"
//                   font.pointSize: ScreenTools.defaultFontPointSize*1.4
//                   anchors.fill: parent
//                   horizontalAlignment: Text.AlignHCenter
//                   verticalAlignment: Text.AlignVCenter
//                   color: (QGCCwGimbalController.btnState & 0x00000100) ? "#ff0000" : qgcPal.text
//                   visible: !txtCont2.visible
//                }

//                Text {
//                   id:txtCont2
//                   text: "PIC"
//                   font.pointSize: ScreenTools.defaultFontPointSize*1.6
//                   anchors.fill: parent
//                   horizontalAlignment: Text.AlignHCenter
//                   verticalAlignment: Text.AlignVCenter
//                   color:"#ff0000"
//                   visible: false
//                }
//            }
//            Rectangle{
//                width:  photoVideoControlBox.width
//                height: photoVideoControlBox.height/3
//                color: "transparent"
//                Image {
//                    id:tPhoto
//                    source: "qrc:/qml/QGCCwGimbal/Controls/TakePhoto.png"
//                    sourceSize.width: ScreenTools.defaultFontPixelHeight*1.4
//                    anchors.centerIn: parent
//                }
//                MouseArea{
//                    anchors.fill: parent
//                    cursorShape: "PointingHandCursor"
//                    onPressed: {
//                        tPhoto.source = "qrc:/qml/QGCCwGimbal/Controls/TakePhotoActive.png"
//                        txtCont2.visible = true;
//                    }
//                    onReleased: {
//                        QGCCwGimbalController.takePhoto();
//                        tPhoto.source = "qrc:/qml/QGCCwGimbal/Controls/TakePhoto.png"
//                        txtCont2.visible = false;
//                    }
//                }
//            }

//        }
//    }

    Rectangle{
        id:zoomRect
        width:ScreenTools.isMobile ? ScreenTools.defaultFontPixelWidth*3.8 : ScreenTools.defaultFontPixelWidth*3
        height: ScreenTools.isMobile ? ScreenTools.defaultFontPixelWidth*17.4 :ScreenTools.defaultFontPixelWidth*14.2
        // anchors.bottom: parent.bottom
        anchors.top: parent.top //edit
        anchors.right: parent.right
        //anchors.rightMargin: isVisibleBtn ? (ScreenTools.isMobile ? ScreenTools.defaultFontPixelWidth * 15 : ScreenTools.defaultFontPixelWidth * 22) : ( ScreenTools.isMobile ? ScreenTools.defaultFontPixelWidth : ScreenTools.defaultFontPixelWidth * 2)
        anchors.rightMargin: isVisibleBtn
            ? (ScreenTools.isMobile ? ScreenTools.defaultFontPixelWidth * 6
                                    : ScreenTools.defaultFontPixelWidth * 12)
            : (ScreenTools.isMobile ? ScreenTools.defaultFontPixelWidth * 0.5
                                    : ScreenTools.defaultFontPixelWidth * 1)

        anchors.bottomMargin: ScreenTools.isMobile ?  ScreenTools.defaultFontPixelWidth * 1.3 : ScreenTools.defaultFontPixelWidth * 6
        color: ScreenTools.isMobile ? Qt.rgba(1,1,1,0.4) : Qt.rgba(0,0,0,0.35)
        radius: ScreenTools.defaultFontPixelWidth / 2
        z:QGroundControl.zOrderTopMost
        visible: !_mainWindowIsMap //edit



        Item{
            id:headerColumn
            height:ScreenTools.defaultFontPixelWidth*1.5
            width: zoomRect.width
            anchors.top: parent.top
            anchors.topMargin: ScreenTools.isMobile ? 4:2
            Label {
                anchors.centerIn: parent
                color: "#fff"
                font.bold: true
                font.pointSize: ScreenTools.isMobile ? ScreenTools.defaultFontPixelWidth : ScreenTools.defaultFontPixelWidth*1.8
                text:"+"
            }
        }
        Item{
            id:bottomColumn
            height: ScreenTools.defaultFontPixelWidth*1.5
            width: zoomRect.width
            anchors.bottom: parent.bottom
            anchors.bottomMargin: ScreenTools.isMobile ? 2:1
            Label {
                color: "#fff"
                anchors.centerIn: parent
                font.bold: true
                font.pointSize: ScreenTools.isMobile ? ScreenTools.defaultFontPixelWidth*1.4 : ScreenTools.defaultFontPixelWidth*1.8
                text:"-"
            }
        }

        Rectangle{
            id:circleRect
            width:zoomRect.width
            height: width
            radius:width/2
            color: "#fff"
            y: (zoomRect.height-circleRect.height)/2

            MouseArea{
                anchors.fill: parent
                cursorShape: "PointingHandCursor"
                hoverEnabled: true
                onEntered:
                {
                    circleRect.color = "#FFF291"
                }
                onExited:
                {
                    circleRect.color = "#FFF"
                }
            }
        }
        MouseArea{
            id:dragArea
            anchors.fill: parent
            anchors.leftMargin: -ScreenTools.defaultFontPixelWidth*1.2
            onPressed: {
                handlePosition(mouse.y)
                updateCirclePosition(mouse.y)

            }

            onPositionChanged:{
                handlePosition(mouse.y)
                updateCirclePosition(mouse.y)

            }
            onReleased: {
                circleRect.color = "#FFF"
                circleRect.y = (zoomRect.height-circleRect.height)/2
//                lastState=0
//                QGCCwGimbalController.videoZoom(0);
                if (lastState !== 0) {
                  lastState = 0
                  QGCCwGimbalController.videoZoom(0);
                }
            }

            // 处理位置逻辑的函数
           function handlePosition(yPos) {

                let newState = 0;
                if (yPos < (zoomRect.height/2 - deadZone/2)) {
                   newState = 1;  // 顶部区域：放大
                } else if (yPos > (zoomRect.height/2 + deadZone/2)) {
                   newState = -1; // 底部区域：缩小
                } else {
                   newState = 0;  // 死区：停止
                }
                // 状态变化处理
                if (newState !== lastState) {
                    // 状态切换时需要发送停止命令的情况：
                    // 1. 从放大切换到缩小
                    // 2. 从缩小切换到放大
                    // 3. 从任何状态切换到死区
                    if ((lastState === 1 && newState === -1) ||
                            (lastState === -1 && newState === 1) ||
                            (newState === 0 && lastState !== 0)) {

                        QGCCwGimbalController.videoZoom(0);
                    }

                    // 发送新状态命令（如果是非零状态）
                    if (newState !== 0) {
                        QGCCwGimbalController.videoZoom(newState);
                    }

                    // 更新状态
                    lastState = newState;
                }



           }
           // 更新圆形位置
           function updateCirclePosition(yPos) {
               if (yPos < circleRect.height / 2) {
                   circleRect.y = 0
               } else if (yPos > zoomRect.height - circleRect.height / 2) {
                   circleRect.y = zoomRect.height - circleRect.height
               } else {
                   circleRect.y = yPos - circleRect.height / 2
               }
           }


        }
    }

    TelemetryValuesBar {
        id:                 telemetryPanel
        x:                  recalcXPosition()
        anchors.margins:    _toolsMargin

        // States for custom layout support
        states: [
            State {
                name: "bottom"
                when: telemetryPanel.bottomMode

                AnchorChanges {
                    target: telemetryPanel
                    anchors.top: undefined
                    anchors.bottom: parent.bottom
                    anchors.right: undefined
                    anchors.verticalCenter: undefined
                }

                PropertyChanges {
                    target: telemetryPanel
                    x: recalcXPosition()
                }
            },

            State {
                name: "right-video"
                when: !telemetryPanel.bottomMode && photoVideoControl.visible

                AnchorChanges {
                    target: telemetryPanel
                    anchors.top: photoVideoControl.bottom
                    anchors.bottom: undefined
                    anchors.right: parent.right
                    anchors.verticalCenter: undefined
                }
            },

            State {
                name: "right-novideo"
                when: !telemetryPanel.bottomMode && !photoVideoControl.visible

                AnchorChanges {
                    target: telemetryPanel
                    anchors.top: undefined
                    anchors.bottom: undefined
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        ]

        function recalcXPosition() {
            // First try centered
            var halfRootWidth   = _root.width / 2
            var halfPanelWidth  = telemetryPanel.width / 2
            var leftX           = (halfRootWidth - halfPanelWidth) - _toolsMargin
            var rightX          = (halfRootWidth + halfPanelWidth) + _toolsMargin
            if (leftX >= parentToolInsets.leftEdgeBottomInset || rightX <= parentToolInsets.rightEdgeBottomInset ) {
                // It will fit in the horizontalCenter
                return halfRootWidth - halfPanelWidth
            } else {
                // Anchor to left edge
                return parentToolInsets.leftEdgeBottomInset + _toolsMargin
            }
        }
    }

    //-- Virtual Joystick
    Loader {
        id:                         virtualJoystickMultiTouch
        z:                          QGroundControl.zOrderTopMost + 1
        width:                      parent.width  - (_pipOverlay.width / 2)
        height:                     Math.min(parent.height * 0.25, ScreenTools.defaultFontPixelWidth * 16)
        visible:                    _virtualJoystickEnabled && !QGroundControl.videoManager.fullScreen && !(_activeVehicle ? _activeVehicle.usingHighLatencyLink : false)
        anchors.bottom:             parent.bottom
        anchors.bottomMargin:       parentToolInsets.leftEdgeBottomInset + ScreenTools.defaultFontPixelHeight * 2
        anchors.horizontalCenter:   parent.horizontalCenter
        source:                     "qrc:/qml/VirtualJoystick.qml"
        active:                     _virtualJoystickEnabled && !(_activeVehicle ? _activeVehicle.usingHighLatencyLink : false)

        property bool autoCenterThrottle: QGroundControl.settingsManager.appSettings.virtualJoystickAutoCenterThrottle.rawValue

        property bool _virtualJoystickEnabled: QGroundControl.settingsManager.appSettings.virtualJoystick.rawValue
    }

    FlyViewToolStrip {
        id:                     toolStrip
        anchors.leftMargin:     _toolsMargin + parentToolInsets.leftEdgeCenterInset
        anchors.topMargin:      _toolsMargin + parentToolInsets.topEdgeLeftInset
        anchors.left:           parent.left
        anchors.top:            parent.top
        z:                      QGroundControl.zOrderWidgets
        maxHeight:              parent.height - y - parentToolInsets.bottomEdgeLeftInset - _toolsMargin
        //visible:                !QGroundControl.videoManager.fullScreen
        visible: _mainWindowIsMap //edit

        onDisplayPreFlightChecklist: mainWindow.showPopupDialogFromComponent(preFlightChecklistPopup)

        property real leftInset: x + width

        //new add 3
        property bool isVisibleInput : false

        onIsVisibleInputChanged: {
            ipInput.visible = isVisibleInput
        }

    }

    FlyViewAirspaceIndicator {
        anchors.top:                parent.top
        anchors.topMargin:          ScreenTools.defaultFontPixelHeight * 0.25
        anchors.horizontalCenter:   parent.horizontalCenter
        z:                          QGroundControl.zOrderWidgets
        show:                       mapControl.pipState.state !== mapControl.pipState.pipState
    }

    VehicleWarnings {
        anchors.centerIn:   parent
        z:                  QGroundControl.zOrderTopMost
    }

    MapScale {
        id:                 mapScale
        anchors.margins:    _toolsMargin
        anchors.left:       toolStrip.right
        anchors.top:        parent.top
        mapControl:         _mapControl
        buttonsOnLeft:      false
        visible:            !ScreenTools.isTinyScreen && QGroundControl.corePlugin.options.flyView.showMapScale && mapControl.pipState.state === mapControl.pipState.fullState

        property real centerInset: visible ? parent.height - y : 0
    }

    Component {
        id: preFlightChecklistPopup
        FlyViewPreFlightChecklistPopup {
        }
    }
}
