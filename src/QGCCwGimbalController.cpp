#include "QGCCwGimbalController.h"
#include <QUdpSocket>
#include <QNetworkDatagram>
#include <QDebug>
#include <QTimer>

#include "QGCApplication.h"
#include "MultiVehicleManager.h"
#include "Vehicle.h"
#include <QJsonObject>
#include <QJsonDocument>
#include <QNetworkRequest>
#include <QNetworkReply>

// =====================================================
// CRC16 Calculation (CCITT-FALSE) - ตามมาตรฐาน GCU
// =====================================================
static uint16_t CalculateCrc16(const uint8_t *ptr, uint16_t len)
{
    uint16_t crc = 0x0000;
    const uint16_t crc_ta[16] = {
        0x0000, 0x1021, 0x2042, 0x3063,
        0x4084, 0x50A5, 0x60C6, 0x70E7,
        0x8108, 0x9129, 0xA14A, 0xB16B,
        0xC18C, 0xD1AD, 0xE1CE, 0xF1EF
    };

    while (len--) {
        uint8_t da = crc >> 12;
        crc <<= 4;
        crc ^= crc_ta[da ^ (*ptr >> 4)];

        da = crc >> 12;
        crc <<= 4;
        crc ^= crc_ta[da ^ (*ptr & 0x0F)];

        ptr++;
    }
    return crc;
}

// =====================================================
// Constructor
// =====================================================
QGCCwGimbalController::QGCCwGimbalController(QObject *parent)
    : QObject(parent)
{
    _udp = new QUdpSocket(this);
    
    // Bind Port 2338 เพื่อรอรับ Telemetry
    _udp->bind(QHostAddress::AnyIPv4, 2338, QUdpSocket::ShareAddress | QUdpSocket::ReuseAddressHint);

    connect(_udp, &QUdpSocket::readyRead, this, &QGCCwGimbalController::_readPendingDatagrams);

    _gcuAddr = QHostAddress::Broadcast;
    _gcuPort = 2337;
    _isTelemetryReceived = false;

    _networkManager = new QNetworkAccessManager(this);

    qDebug() << "[CW] Gimbal Controller Initialized";

}

// =====================================================
// Core Function: ส่งข้อมูลดิบไปยัง Gimbal (72 Bytes)
// =====================================================
void QGCCwGimbalController::_sendRawSpeed(int16_t pitchSpeed, int16_t yawSpeed)
{
    QByteArray pkt(72, 0x00);

    // --- Header ---
    pkt[0] = (char)0xA8;
    pkt[1] = (char)0xE5;
    pkt[2] = 0x48; // Length 72
    pkt[3] = 0x00;
    pkt[4] = 0x02; // Version

    // --- Control Data (Byte 5-10) ---
    // Byte 7-8: Pitch Speed (Little Endian)
    pkt[7] = pitchSpeed & 0xFF;
    pkt[8] = (pitchSpeed >> 8) & 0xFF;

    // Byte 9-10: Yaw Speed (Little Endian)
    pkt[9]  = yawSpeed & 0xFF;
    pkt[10] = (yawSpeed >> 8) & 0xFF;

    // --- Status ---
    pkt[11] = 0x04; // Control Valid (B2=1)

    // --- Command Order (Byte 69) ---
    // ใช้ 0x01 (Speed Mode) ตามที่คุณทดสอบแล้วว่าเวิร์ค
    pkt[69] = 0x01; 

    // --- CRC Calculation ---
    uint16_t crc = CalculateCrc16(reinterpret_cast<const uint8_t*>(pkt.constData()), 70);
    pkt[70] = (crc >> 8) & 0xFF;
    pkt[71] = crc & 0xFF;

    _udp->writeDatagram(pkt, _gcuAddr, _gcuPort);
}

// =====================================================
// Public APIs (สำหรับเรียกใช้งานจาก UI/Keyboard)
// =====================================================

void QGCCwGimbalController::pitchUp(float speedInput)
{
    // แนะนำใช้ค่าประมาณ 100 สำหรับความเร็วปกติ
    _sendRawSpeed(static_cast<int16_t>(speedInput), 0);
}

void QGCCwGimbalController::pitchDown(float speedInput)
{
    _sendRawSpeed(static_cast<int16_t>(-speedInput), 0);
}

void QGCCwGimbalController::yawLeft(float speedInput)
{
    _sendRawSpeed(0, static_cast<int16_t>(-speedInput));
}

void QGCCwGimbalController::yawRight(float speedInput)
{
    _sendRawSpeed(0, static_cast<int16_t>(speedInput));
}

void QGCCwGimbalController::stop()
{
    _sendRawSpeed(0, 0);
}

// =====================================================
// รับและประมวลผล Telemetry
// =====================================================
void QGCCwGimbalController::_readPendingDatagrams()
{
    while (_udp->hasPendingDatagrams()) {
        QNetworkDatagram d = _udp->receiveDatagram();
        QByteArray data = d.data();

        // ตรวจสอบ Header ของ Telemetry (0x8A 0x5E)
        if (data.size() >= 72 && (uint8_t)data[0] == 0x8A && (uint8_t)data[1] == 0x5E)
        {
            if (!_isTelemetryReceived) {
                //_rxCount++;
                _isTelemetryReceived = true;
                _gcuAddr = d.senderAddress();
                _gcuPort = d.senderPort();
                
                qDebug() << "[CW] Connected to GCU at:" << _gcuAddr.toString() << ":" << _gcuPort;

                // [FIX] ส่งคำสั่งหยุดไป 1 ครั้งทันทีที่เชื่อมต่อได้ เพื่อให้ Gimbal สลับเข้าโหมด 0x01 รอไว้
                // ช่วยลดอาการ Reboot/กระตุก ตอนที่เริ่มควบคุมครั้งแรก
                QTimer::singleShot(500, this, &QGCCwGimbalController::stop); 
            }
            
            _parseGimbalTelemetry(data);
        }
    }
}

void QGCCwGimbalController::_parseGimbalTelemetry(const QByteArray &data)
{
    // แกะค่าจาก Byte ตาม Manual
    auto readInt16 = [&](int index) -> int16_t {
        return (int16_t)((uint8_t)data[index] | ((uint8_t)data[index+1] << 8));
    };

    // ตัวอย่างการอ่านค่า Pitch/Roll/Yaw (ปรับ index ตามรุ่นกล้องของคุณ)
    int16_t rawPitch = readInt16(7); 
    int16_t rawRoll  = readInt16(9); 
    int16_t rawYaw   = readInt16(11);

    // อัปเดต Property ให้ QML
    _currentPitch = rawPitch / 100.0;
    _currentRoll  = rawRoll  / 100.0;
    _currentYaw   = rawYaw   / 100.0;

    emit pitchChanged();
    emit rollChanged();
    emit yawChanged();
}

// =====================================================
// ฟังก์ชันส่งพิกัดถ่ายรูปไปยัง Python Server
// =====================================================
void QGCCwGimbalController::sendScreenCapture()
{
    double lat = 0.0, lon = 0.0, h_amsl = 0.0;

    Vehicle* vehicle = qgcApp()->toolbox()->multiVehicleManager()->activeVehicle();
    if (vehicle) {
        lat = vehicle->coordinate().latitude();
        lon = vehicle->coordinate().longitude();
        h_amsl = vehicle->altitudeAMSL()->rawValue().toDouble();
    }

    if (qIsNaN(lat)) lat = 0.0;
    if (qIsNaN(lon)) lon = 0.0;
    if (qIsNaN(h_amsl)) h_amsl = 0.0;

    QJsonObject json;
    json["command"] = "CAPTURE_NOW";
    json["lat"]     = lat;
    json["lon"]     = lon;
    json["h"]       = h_amsl;
    
    QJsonDocument doc(json);
    QByteArray postData = doc.toJson();

    qDebug() << "[CW] Sending Capture Trigger:" << lat << lon << h_amsl;

    QNetworkRequest request(QUrl("http://localhost:8000/pose")); 
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");

    if (_networkManager) {
        QNetworkReply *reply = _networkManager->post(request, postData);
        connect(reply, &QNetworkReply::finished, reply, &QNetworkReply::deleteLater);
    }
}