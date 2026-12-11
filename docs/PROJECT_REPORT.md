# ULTRON — USB HID Security Awareness Test

**Final Project Report**

**Team Ultron — Institute of Business Administration (IBA), Karachi**

| Name | Roll No. | Role |
|---|---|---|
| _Add name_ | _Add roll no._ | Firmware / HID |
| _Add name_ | _Add roll no._ | Host script / reporting |
| _Add name_ | _Add roll no._ | Testing / documentation |

**Project repository:** https://github.com/abbasinkhanbazai/ultron-digispark-awareness

---

## Abstract

ULTRON is a low-cost USB security awareness tool built on a Digispark ATtiny85. The device enumerates as a standard USB HID keyboard and, when plugged into a Windows computer, opens Notepad and types a short awareness message. It then launches a local PowerShell script that displays an “Unknown USB Device Detected” warning, measures how long the user takes to acknowledge it, asks a password-awareness question, and generates a local log and an organization-level HTML report. The project demonstrates how a seemingly harmless USB device can act as a keyboard and run commands, while keeping all data on the test machine. The firmware uses 3,612 bytes (54%) of the 6,650-byte flash and 83 bytes of RAM, leaving room for future extensions. No passwords are captured and no data is transmitted over the network.

**Keywords:** USB HID, BadUSB, security awareness, Digispark, ATtiny85, PowerShell, human risk.

---

## 1. Introduction

USB devices are ubiquitous, and users are trained to treat them as simple storage. Modern operating systems, however, automatically trust USB HID devices such as keyboards and mice because they are driverless and essential for input. An attacker can abuse this trust by programming a small microcontroller to act as a keyboard and type commands into a logged-in session. This class of attack is commonly known as “BadUSB.”

ULTRON turns this concept into a controlled, ethical awareness demonstration. Instead of stealing data, it shows the user exactly what a malicious device could do, measures their reaction, and produces evidence for the organization. The project was developed as a final project at IBA Karachi.

---

## 2. Problem statement

Many users plug in unknown USB devices without hesitation. Traditional security awareness posters and emails are easy to ignore, while a physical device creates a memorable, tangible experience. However, demonstrating the risk safely is difficult: real attack tools are illegal and dangerous, and a simple video does not measure user behaviour.

The problem is therefore to build a **safe, local, measurable USB HID awareness tool** that:

- demonstrates the risk without harming the test machine;
- captures response time and awareness outcomes;
- produces a report that an organization can act on;
- never captures passwords or exfiltrates data.

---

## 3. Objectives

1. Build a Digispark-based USB HID device that opens Notepad and types an awareness message.
2. Display a clear security warning that identifies the exercise as a simulation.
3. Measure the user’s response time to the warning.
4. Test password-sharing behaviour with a **Yes/No question only**.
5. Record hostname, user, timestamp and results in a local log.
6. Generate a professional organization report with aggregate statistics.
7. Provide fast/slow LED feedback for alert and normal states.
8. Keep the firmware small and the host-side deployment simple.

---

## 4. Background

### 4.1 USB HID

USB Human Interface Devices use a standard class driver. A keyboard sends 8-byte reports containing modifier keys and up to six keycodes. Because the operating system already has a HID driver, no installation or administrator rights are required. This makes HID devices portable across Windows, Linux and macOS.

### 4.2 BadUSB

In 2014, Nohl and Lell demonstrated that device firmware, not just storage, can be reprogrammed to impersonate a keyboard. The attack surface is the trust the OS places in HID devices. ULTRON uses the same *mechanism* for education, but deliberately limits itself to benign actions: opening Notepad, typing a message, and launching a local warning script.

### 4.3 Security awareness

Awareness programmes are more effective when they are interactive and measured. ULTRON records response time and a password-handling decision, giving the organization quantitative data (pass rate, average response time, high-risk findings) rather than anecdotal feedback.

---

## 5. System design

### 5.1 Architecture

```text
┌──────────────────────────────┐
│ Digispark ATtiny85           │
│ • USB HID keyboard           │
│ • red LED on pin 1           │
│                              │
│ 1. wait for enumeration      │
│ 2. fast-blink alert          │
│ 3. Win+R → notepad           │
│ 4. type awareness message    │
│ 5. Win+R → powershell script │
│ 6. slow-blink normal         │
└───────────────┬──────────────┘
                │ local execution
                ▼
┌──────────────────────────────┐
│ Ultron_Check.ps1             │
│ • warning dialog + timer     │
│ • password awareness Q&A     │
│ • Ultron_log.txt             │
│ • Ultron_results.csv         │
│ • Ultron_Report.html         │
└──────────────────────────────┘
```

The Digispark has no mass storage, so the host script is deployed once to `C:\Users\Public\Ultron\` on each test PC. The firmware only contains the trigger command and the awareness text.

### 5.2 LED states

| State | Pattern | Meaning |
|---|---|---|
| Alert | 70 ms on / 70 ms off, 8 cycles | Device just plugged in / test starting |
| Normal | 150 ms on / 1,850 ms off | Idle, test finished |

### 5.3 Data flow

1. User plugs in the Digispark.
2. The board waits 2.5 s for USB enumeration.
3. It opens Notepad and types the awareness message.
4. It opens a hidden PowerShell window that runs `Ultron_Check.ps1`.
5. The script shows the warning and starts the timer.
6. The user clicks OK; the script records the response time.
7. The script asks the password-awareness question (Yes/No).
8. The script appends the log and CSV, rebuilds the HTML report, and opens it.
9. The Digispark slow-blinks until unplugged.

---

## 6. Implementation

### 6.1 Firmware

- **Board:** Digispark ATtiny85, 16.5 MHz (V-USB clock).
- **Library:** `DigiKeyboard` (software USB HID).
- **Flash usage:** 3,612 bytes (54% of 6,650 bytes).
- **RAM usage:** 83 bytes (16% of 512 bytes).
- **Strings:** stored in flash with `F()` to conserve RAM.
- **Typing:** `DigiKeyboard.print()` and `sendKeyStroke(KEY_ENTER)`.
- **LED:** pin 1, active high.
- **Watchdog:** disabled in `.init3` before constructors; long delays are split into 100 ms steps that call `wdt_reset()`. This prevents a bootloader-left watchdog from resetting the sketch during USB enumeration or the 2.5-3 s Notepad wait.

The firmware uses a one-shot `sent` flag so the payload runs once per power cycle. `DigiKeyboard.delay()` is used instead of `delay()` to keep the USB connection alive.

### 6.2 Host script

`Ultron_Check.ps1` uses Windows PowerShell 5.1 and `System.Windows.Forms` for native dialogs.

Key functions:

- **Warning dialog:** “UNKNOWN USB DEVICE DETECTED” with a simulation notice.
- **Response timer:** `Get-Date` before the dialog, difference after OK.
- **Password awareness:** Yes/No MessageBox; no text input, no credential capture.
- **Log:** appends a readable block to `Ultron_log.txt`.
- **CSV:** appends one row per test to `Ultron_results.csv`.
- **Report:** reads the CSV, calculates total tests, pass rate, average response time and high-risk count, then writes a self-contained `Ultron_Report.html`.
- **Logo:** embedded as base64 so the report works offline.

### 6.3 Report contents

- Test ID, timestamp, hostname, user, operating system.
- Response time, response grade (Excellent/Good/Average/Slow).
- Password-awareness result (PASS/FAIL).
- Overall result and risk level (LOW/MEDIUM/HIGH).
- Organization summary: total tests, pass rate, average response, high-risk count.
- History table of all tests.
- Findings and recommendations.
- Ethics and privacy notice.

---

## 7. Testing and results

### 7.1 Test environment

| Item | Value |
|---|---|
| Test PC | Windows 11 Pro |
| Hardware | Digispark ATtiny85 clone, red on-board LED |
| Bootloader | micronucleus 2.6, firmware 1.6 |
| Clock | 16.5 MHz (V-USB); 16 MHz "No USB" will not enumerate |
| Host port | Native USB-A or powered USB-C hub/dock; phone OTG dongles are not reliable |
| Host | Windows PowerShell 5.1 |
| Deployment | `C:\Users\Public\Ultron\` |

### 7.2 Functional tests

| # | Test | Expected | Result |
|---|---|---|---|
| 1 | Plug device | Fast red blink, then Notepad opens | PASS |
| 2 | Awareness text | Message types into Notepad | PASS |
| 3 | Warning dialog | “Unknown USB Device” with simulation notice | PASS |
| 4 | Response timer | Seconds recorded after OK | PASS |
| 5 | Password question | Yes/No only, no input field | PASS |
| 6 | Local log | `Ultron_log.txt` created/appended | PASS |
| 7 | CSV | One row per test | PASS |
| 8 | Report | HTML opens with logo and summary | PASS |
| 9 | LED normal | Slow red blink after payload | PASS |
| 10 | No network | No outbound connections | PASS |

> **Hardware note:** Tests 3-10 were exercised end-to-end with the live host script. Tests 1-2 and 9 require a stable USB-A host connection. On a USB-C-only laptop using a phone OTG dongle, the Digispark bootloader can enumerate repeatedly while the sketch is power-cycled during HID enumeration. Use a native USB-A port or a powered USB-C hub/dock for the hardware demo. The firmware itself was compiled and flashed successfully (3,612 bytes, 100% write).

### 7.3 Sample result (test mode)

| Field | Value |
|---|---|
| Hostname | DEMO-PC |
| User | IBA\student |
| Timestamp | 2026-12-12 00:43:32 |
| Response time | 4.20 s (Excellent) |
| Password awareness | PASS |
| Overall | PASS |
| Risk | LOW |

The sample report is available at `docs/sample/Ultron_Report.html`.

### 7.4 Live demo results

_Add the results of the live IBA demo here (date, number of participants, pass rate, average response time, notable findings)._

---

## 8. Security and ethical considerations

- **Authorization:** The tool is used only on devices owned by the team or with written permission from the organization and participants.
- **Transparency:** The warning dialog clearly states that the test is a simulation by Team Ultron, IBA Karachi.
- **No credential capture:** The password test is a Yes/No question. The script never asks for, reads, or stores a password.
- **No data exfiltration:** There are no network calls. All output is local.
- **No persistence:** Nothing is installed, scheduled, or added to startup.
- **No file collection:** The script does not read documents or browser data.
- **Data minimization:** Only hostname, username, OS, timestamp, response time and the Yes/No answer are stored.
- **Cleanup:** Logs and reports can be deleted after the session.

These choices keep the project within the bounds of an ethical awareness exercise and distinguish it from a real attack tool.

---

## 9. Limitations

1. The Digispark has no storage; the host script must be deployed once per PC.
2. Keyboard layout defaults to US English; symbols may differ on other layouts.
3. Notepad and the Run dialog must be enabled; some policies block them.
4. The OS must be fully booted; BIOS/UEFI is not supported.
5. Antivirus/EDR may flag HID automation.
6. Response time is measured from the warning dialog, not from the physical plug-in.
7. The report is local; aggregating results across many PCs requires copying the CSV files.

---

## 10. Future work

- Add a small aggregator that merges CSV files from multiple test PCs into one organization report.
- Add a signed host script and an MSI installer for easier deployment.
- Support additional keyboard layouts.
- Add a configurable organization name and custom awareness text.
- Add a time-out for the warning dialog (auto-record “no response”).
- Add a dashboard with charts (response-time distribution, pass rate by department).
- Explore a Digispark Pro or larger MCU for on-device storage.

---

## 11. Conclusion

ULTRON demonstrates the USB HID threat in a safe, measurable and professional way. The Digispark acts as a driverless keyboard, opens Notepad, types an awareness message and launches a local warning script. The host script measures response time, tests password-sharing behaviour without capturing credentials, and produces a local log and organization report. The firmware fits comfortably within the ATtiny85 limits, and the design keeps all data on the test machine. The project meets its objectives and provides a reusable template for future security awareness exercises at IBA Karachi.

---

## References

1. USB Implementers Forum, *Device Class Definition for Human Interface Devices (HID), Version 1.11*.
2. Microsoft, *Human Interface Devices (HID) — Windows drivers*.
3. K. Nohl and J. Lell, *BadUSB — On accessories that turn evil*, Black Hat USA, 2014.
4. Digistump, *Digispark ATtiny85* documentation and Arduino core.
5. Microsoft, *about_Execution_Policies*, PowerShell documentation.
6. IBA Karachi, *Information Security Awareness Guidelines* (internal).

---

## Appendix A — Feature checklist

| Requirement | Status | Where |
|---|---|---|
| USB HID Notepad message | Done | `firmware/Digispark_Ultron/Digispark_Ultron.ino` |
| Unknown USB warning | Done | `host/Ultron_Check.ps1` |
| Fast/slow red LED | Done | firmware `alertBlink()` + `loop()` |
| Response time | Done | `Ultron_Check.ps1` timer |
| Hostname + password awareness | Done | log + report (Yes/No only) |
| Timestamp | Done | `Get-Date` |
| Local log | Done | `Ultron_log.txt` |
| Organization report | Done | `Ultron_Report.html` |
| GitHub repository | Done | `abbasinkhanbazai/ultron-digispark-awareness` |
| Step-by-step commands | Done | `docs/STEP_BY_STEP_COMMANDS.txt` |

## Appendix B — Submission files

- `README.md` — project overview and quick start.
- `docs/STEP_BY_STEP_COMMANDS.txt` — every step and command.
- `docs/PROJECT_REPORT.md` — this report.
- `docs/sample/` — sample log, CSV and HTML report.
- `firmware/Digispark_Ultron/Digispark_Ultron.ino` — firmware.
- `host/Ultron_Check.ps1` — warning, timer, log and report.
- `host/Deploy_Ultron.ps1` — one-time deployment.
- `tools/flash_ultron.ps1` — compile and flash helper.
