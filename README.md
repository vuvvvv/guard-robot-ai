# Smart Guard Robot

<p align="center">
  <img src="assets/icon.png" width="10%">
</p>

<h1 align="center"> الراصد الذكي</h1>
<h3 align="center">Intelligent Quadruped Scout & Guard Robot</h3>

<p align="center">
  <img src="https://img.shields.io/badge/AI-Assisted-success?style=for-the-badge">
  <img src="https://img.shields.io/badge/Live-Camera_Stream-blue?style=for-the-badge">
  <img src="https://img.shields.io/badge/Scout-Mode-orange?style=for-the-badge">
  <img src="https://img.shields.io/badge/Guard-Mode-red?style=for-the-badge">
  <img src="https://img.shields.io/badge/WebSocket-Real_Time-purple?style=for-the-badge">
</p>

<p align="center">
  <img src="assets/3.gif" width="180"/>
  &nbsp;&nbsp;
  <img src="assets/4.gif" width="260"/>
  &nbsp;&nbsp;
  <img src="assets/5.gif" width="180"/>
</p>

<br>

Smart Guard is an AI-assisted quadruped surveillance robot that combines intelligent sensor monitoring, real-time camera streaming, and autonomous patrol capabilities. Controlled through a Flutter application over WebSocket, it operates in Manual, Scout, and Guard modes for exploration, monitoring, and security tasks.

<br>

## Key Features

- 🤖 Quadruped walking robot
- 🧠 Sensor-assisted intelligence
- 📷 Live camera streaming
- 📡 Motion & presence detection
- 🛡️ Autonomous guard mode
- 🔍 Environment scouting mode
- 🎮 Real-time manual control
- 📱 Flutter mobile application

<br>

## Operating Modes

| Mode          | Description                                                                             |
| ------------- | --------------------------------------------------------------------------------------- |
| 🕹️ **Manual** | Full movement control (forward / backward / left / right) via the app                   |
| 🔍 **Scout**  | Robot scans the environment using distance sensor and camera, streaming data to the app |
| 🛡️ **Guard**  | Automatically detects people via LD2420 and sends an instant alert with direction       |

<br>

## Intelligent Behavior

The robot combines data from:

- HC-SR04 distance sensor
- LD2420 presence sensor
- Camera stream

to improve environment awareness, obstacle detection,
target monitoring, and autonomous guard operations.

<br>

<table align="center">
<tr>
<td align="center">
<br>
<img src="assets/1.gif" width="500"/>
</td>
</tr>
</table>

## Hardware

| Component             | Model                         |
| --------------------- | ----------------------------- |
| Single-board computer | Raspberry Pi                  |
| Servo controller      | PCA9685 (16-channel)          |
| Servos                | 8× 180° servos + 1 scan servo |
| Distance sensor       | HC-SR04                       |
| Presence sensor       | LD2420 (OT1 / OT2)            |
| Camera                | Raspberry Pi Camera           |
| App                   | Flutter (Android / iOS)       |

<br>

<table align="center">
<tr>
<td align="center">
<br>
<img src="assets/4.jpg" width="500"/>
</td>
</tr>
</table>

## Servo Channel Map — PCA9685

| Channel | Leg         | Joint      | Function             |
| ------- | ----------- | ---------- | -------------------- |
| 0       | Front Left  | Upper      | Swing (left / right) |
| 1       | Front Left  | Lower      | Lift (up / down)     |
| 2       | Front Right | Upper      | Swing (left / right) |
| 3       | Front Right | Lower      | Lift (up / down)     |
| 4       | Back Left   | Upper      | Swing (left / right) |
| 5       | Back Left   | Lower      | Lift (up / down)     |
| 6       | Back Right  | Upper      | Swing (left / right) |
| 7       | Back Right  | Lower      | Lift (up / down)     |
| 15      | —           | Scan servo | Rotate HC-SR04       |

> All servos start at **90°**. Right-side legs are automatically mirrored in firmware: `angle = 180 - angle`

<br>
<table align="center">
<tr>
<td align="center">
<br>
<img src="assets/9.jpg" width="500"/>
</td>
</tr>
</table>

## Wiring

### PCA9685 → Raspberry Pi

| PCA9685 | Raspberry Pi |
| ------- | ------------ |
| VCC     | 5V           |
| GND     | GND          |
| SDA     | GPIO 2       |
| SCL     | GPIO 3       |

### HC-SR04

| HC-SR04 | Raspberry Pi                        |
| ------- | ----------------------------------- |
| VCC     | 5V                                  |
| GND     | GND                                 |
| TRIG    | GPIO 23                             |
| ECHO    | GPIO 24 ← voltage divider (1K / 2K) |

> ⚠️ Voltage divider on ECHO: **1K** resistor between ECHO and GPIO24, **2K** between GPIO24 and GND

### LD2420

| LD2420 | Raspberry Pi                |
| ------ | --------------------------- |
| 3.3V   | 3.3V                        |
| GND    | GND                         |
| OT1    | GPIO 17 (presence detected) |
| OT2    | GPIO 27 (motion detected)   |

> ⚠️ Do NOT connect LD2420 to 5V — it runs on **3.3V only**

> All GND pins (Pi, PCA9685, servos, HC-SR04, LD2420) must share a **common ground**

<br>

<br>
<table align="center">
<tr>
<td align="center">
<br>
<img src="assets/10.jpg" width="500"/>
</td>
</tr>
</table>

## WebSocket API

Server runs on port **8765** — camera stream on **8080**.

| Command    | Fields                       | Description                       |
| ---------- | ---------------------------- | --------------------------------- |
| `set_mode` | `mode: manual\|scout\|guard` | Switch operating mode             |
| `move`     | `direction, speed`           | Move the robot (manual mode only) |
| `scan`     | `angle`                      | Rotate scan servo                 |
| `ping`     | —                            | Connection health check           |

<br>

## Running on the Pi

```bash
cd raspberry_pi
pip install websockets adafruit-circuitpython-pca9685 adafruit-circuitpython-motor RPi.GPIO pyserial
python server.py
```

<br>

<br>
<table align="center">
<tr>
<td align="center">
<br>
<img src="assets/2.gif" width="500"/>
</td>
</tr>
</table>

## Running the App

```bash
flutter pub get
flutter run
```

Set the Pi's IP address in the app settings, then select your desired mode.

<br>

<table align="center">
<tr>
<td align="center">
<b>وضع الاستطلاع</b><br>
<img src="assets/2.jpg" width="220"/>
</td>

<td align="center">
<b>الصفحة الرئسيه</b><br>
<img src="assets/main.jpg" width="220"/>
</td>

<td align="center">
<b>وضع الحراسه</b><br>
<img src="assets/3.jpg" width="220"/>
</td>
</tr>
</table>

<br><br>

## 3D Printed Parts

<p align="center">
  <img src="assets/7.jpg" width="200"/>
  &nbsp;&nbsp;
  <img src="assets/11.png" width="500"/>
  &nbsp;&nbsp;
  <img src="assets/6.jpg" width="200"/>
</p>

The [`3D/`](3D/) folder contains all STL files:

<br><br>

## Project Structure

```
Smart-Guard/
├── lib/                        # Flutter app
│   └── main.dart
├── raspberry_pi/               # Robot firmware (obfuscated)
│   ├── server.py               # Main WebSocket server
│   ├── gait.py                 # Walking algorithm 🔒
│   ├── servo_controller.py     # Servo control 🔒
│   ├── sensors.py              # HC-SR04 + LD2420
│   └── camera_stream.py        # Camera streaming
├── 3D/                         # 3D print files
│   ├── Base.stl
│   ├── Leg.stl
│   ├── arm.stl
│   └── ...
└── assets/
```

<br>

[@vuvvvv](https://github.com/vuvvvv)




<br>

## Future Improvements

Planned enhancements for future versions:

- 🤖 Full autonomous navigation
- 🗺️ Real-time mapping (SLAM)
- 🎯 AI object recognition and tracking
- 🔋 Battery monitoring system
- 📍 GPS-based patrol routes
- 🌐 Remote internet control
- 📢 Voice alerts and notifications
- ☁️ Cloud event logging

<br>
