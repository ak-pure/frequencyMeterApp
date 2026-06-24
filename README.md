
# 📡 Frequency & USB Serial Monitor (Flutter App)

A complete Flutter application that monitors measured and generated frequencies from a microcontroller (e.g., ATmega32 + CD4060) via USB Serial (CH340) on Android devices using OTG.

## 🧰 Features

- 📈 Real-time frequency monitoring from external MCU
- 🎚️ Frequency generator control via USB commands
- 🔌 USB serial communication support (CH340 chip)
- 💬 Arduino-like Serial Monitor interface
- 📊 Live chart plotting using `fl_chart`
- 📋 Real-time console log for received/sent data

---

## 📦 Project Structure

```
lib/
├── main.dart                      # Main entry point
├── app_routes.dart               # Handles navigation routes
├── frequancy_monitor_app_new.dart# Frequency monitor screen
└── usb_serial_monitor_app.dart   # Serial monitor screen
```

---

## 📱 Requirements

- Android device with OTG support
- OTG cable
- CH340 USB-to-serial adapter
- External hardware (e.g., ATmega32) sending data via UART

---

## 🧠 Expected Serial Format

External device (e.g., ATmega32 with Timer1 and CD4060 oscillator) should send:

```
MEAS:4321.00,GEN:5000.00
```

- `MEAS:` = measured frequency
- `GEN:` = generated frequency (set from mobile app)

---

## 🧪 How to Use

1. Connect your CH340 serial device to Android using OTG.
2. Launch the app.
3. Select baud rate (9600 recommended).
4. Tap `CONNECT`.
5. Monitor frequencies or send generator commands.
6. Use chart and console to track real-time communication.

---

## 📚 Used Packages

| Package       | Purpose                         |
|---------------|---------------------------------|
| `usb_serial`  | USB serial communication        |
| `fl_chart`    | Plotting dynamic frequency data |
| `flutter/material.dart` | UI framework         |

---

## 📤 Sample Output

### Received data:
```
[RX] 2025-06-22T19:12:30: MEAS:4300.00,GEN:1000.00
```

### Sent frequency:
```
[TX] 2025-06-22T19:12:32: F5000
```

---

## 🧩 Future Improvements

- Add BLE support (Bluetooth Low Energy)
- Local storage with SQLite
- Export logs to CSV
- Full Arabic UI option

---

## 🧑‍💻 Developer
 
🎓 Graduation project: *"Mobile-based Frequency Meter via USB Serial"*

---

## ⚠️ Important Notes

- USB permission must be granted on first use.
- Ensure the external device sends properly formatted UART data.
- Compatible baud rates: 9600, 115200 (recommended).

---

## ✅ Ready to deploy and test on any Android device with OTG support!


---

## 📸 Screenshot

Below is a real screenshot of the app running on an Android phone with a USB-OTG connection to a frequency-measuring microcontroller:

![App Screenshot](screenshot.jpg)

