#ifndef QGCCWGIMBALCONTROLLER_H
#define QGCCWGIMBALCONTROLLER_H

#include <QObject>
#include <QUdpSocket>
#include <QHostAddress>
#include <QTimer>
#include <QNetworkAccessManager>

class QGCCwGimbalController : public QObject
{
    Q_OBJECT

    // Property สำหรับแสดงค่าบนหน้าจอ QML
    Q_PROPERTY(double currentPitch READ currentPitch NOTIFY pitchChanged)
    Q_PROPERTY(double currentRoll  READ currentRoll  NOTIFY rollChanged)
    Q_PROPERTY(double currentYaw   READ currentYaw   NOTIFY yawChanged)

public:
    explicit QGCCwGimbalController(QObject *parent = nullptr);
    ~QGCCwGimbalController() = default;

    // Getter Functions
    double currentPitch() const { return _currentPitch; }
    double currentRoll()  const { return _currentRoll; }
    double currentYaw()   const { return _currentYaw; }

    Q_INVOKABLE void pitchUp(float speedInput);
    Q_INVOKABLE void pitchDown(float speedInput);
    Q_INVOKABLE void yawLeft(float speedInput);
    Q_INVOKABLE void yawRight(float speedInput);
    
    // ฟังก์ชันหยุด
    Q_INVOKABLE void stop();

    // ฟังก์ชันถ่ายรูป
    Q_INVOKABLE void sendScreenCapture();

signals:
    // Signals แจ้งเตือนเมื่อค่าเปลี่ยน
    void pitchChanged();
    void rollChanged();
    void yawChanged();

private slots:
    // ฟังก์ชันอ่านข้อมูล UDP
    void _readPendingDatagrams();

private:
    // Helper Functions
    void _sendRawSpeed(int16_t pitchSpeed, int16_t yawSpeed);
    void _parseGimbalTelemetry(const QByteArray &data);

    // Network Variables
    QUdpSocket* _udp = nullptr;
    QHostAddress    _gcuAddr;
    quint16         _gcuPort;
    bool            _isTelemetryReceived = false;

    // HTTP Manager
    QNetworkAccessManager* _networkManager = nullptr;

    // Stats Counters
    QTimer* _statsTimer = nullptr;

    // Telemetry Data
    double          _currentPitch = 0.0;
    double          _currentRoll  = 0.0;
    double          _currentYaw   = 0.0;
};

#endif // QGCCWGIMBALCONTROLLER_H