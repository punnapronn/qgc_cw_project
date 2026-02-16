#include "qgccwgimballib.h"
#include <QNetworkRequest>
#include <QJsonObject>
#include <QJsonDocument>

QGCCwGimbalController::QGCCwGimbalController(QObject* parent)
    : QObject(parent)
{
    _net = new QNetworkAccessManager(this);
    _timer = new QTimer(this);

    connect(_timer, &QTimer::timeout, this, [this]() {
        _camE += 0.1;
        _camYaw += 1.0;
        emit camPoseChanged();
        sendToApi();
    });

    _timer->start(100);
}

void QGCCwGimbalController::sendToApi()
{
    QUrl url("http://127.0.0.1:8000/camera_pose");
    QNetworkRequest req(url);
    req.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");

    QJsonObject json;
    json["x"] = _camE;
    json["yaw"] = _camYaw;

    _net->post(req, QJsonDocument(json).toJson());
}