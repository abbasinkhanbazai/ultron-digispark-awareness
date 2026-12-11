<p align="center"><img src="host/Ultron.png" width="110" alt="Ultron logo"></p>

<h1 align="center">ULTRON</h1>
<p align="center"><strong>USB HID Security Awareness Test</strong><br>Team Ultron · IBA Karachi · Final Project</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/platform-Windows%2010%2F11-1e6fd9">
  <img alt="Hardware" src="https://img.shields.io/badge/hardware-Digispark%20ATtiny85-e63946">
  <img alt="HID" src="https://img.shields.io/badge/interface-USB%20HID-0f2a4a">
  <img alt="Local only" src="https://img.shields.io/badge/data-local%20only-22c55e">
</p>

---

## What is ULTRON?

ULTRON is a **security awareness demonstration** built on a Digispark ATtiny85. When plugged into a Windows PC, it enumerates as a USB keyboard (HID), opens Notepad, types an awareness message, and launches a local warning dialog. It measures how quickly the user acknowledges the warning, asks a password-awareness question (Yes/No only), and generates a local log plus an organization report.

> **Authorized testing only.** ULTRON is a classroom awareness tool. It does not capture passwords, read files, install anything, or send data anywhere. All output stays on the test computer.

---

## Feature map

| Feature | Implementation |
|---|---|
| **USB HID** | Digispark enumerates as a driverless HID keyboard; opens Notepad and types the awareness message. |
| **Security warning** | Windows warning dialog: **“UNKNOWN USB DEVICE DETECTED”** with a clear simulation notice. |
| **LED indicator** | **Fast red blink** = alert on plug-in; **slow red blink** = normal / idle. |
| **Response time** | Timer starts when the warning appears and stops when the user clicks **OK**. |
| **Hostname / password awareness** | Hostname, user and domain are logged. The password test is a **Yes/No awareness question** — no password is ever captured. |
| **Timestamp** | Local system date and time for every test. |
| **Local log** | `Ultron_log.txt` (human-readable) and `Ultron_results.csv` (report data) on the Desktop. |
| **Organization report** | Self-contained `Ultron_Report.html` with logo, test details, aggregate pass rate, findings and recommendations. |

---

## How it works

```text
┌─────────────────────────────┐
│ Digispark ATtiny85          │
│ USB HID keyboard            │
│                             │
│ 1. Win+R → notepad          │
│ 2. types awareness message  │
│ 3. Win+R → powershell ...   │
└──────────────┬──────────────┘
               │ local script
               ▼
┌─────────────────────────────┐
│ Ultron_Check.ps1            │
│                             │
│ • warning dialog + timer    │
│ • password awareness Q&A    │
│ • Ultron_log.txt            │
│ • Ultron_results.csv        │
│ • Ultron_Report.html        │
└─────────────────────────────┘
```

The Digispark has 6 KB of flash and **no storage**, so it acts as the trigger. The host script is deployed once to `C:\Users\Public\Ultron\` on each test PC (the deployment is a single command, see below).

---

## Quick start

### 1. Deploy the host files (once per test PC)

```powershell
cd "$env:USERPROFILE\Projects\Ultron-Digispark"
powershell -ExecutionPolicy Bypass -File .\host\Deploy_Ultron.ps1
```

Expected: `ULTRON deployed to C:\Users\Public\Ultron`

### 2. Compile and flash the Digispark

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\flash_ultron.ps1
```

When micronucleus prints **“Please plug in the device”**, unplug and replug the Digispark. Expected: `Micronucleus done. Thank you!` and **writing: 100% complete**.

The helper deliberately flashes **without `--run`**. After the write finishes, unplug the board, wait 5 seconds, and plug it back in. That power-cycle starts the sketch. (On some clones `--run` returns `Run error: Input/output error`; the write is usually fine, but a replug is the reliable way to start the app.)

Use a **native USB-A port** or a **powered USB-C hub/dock**. Cheap phone OTG dongles can enumerate the bootloader but power-cycle the board during HID enumeration. If the board only appears as **Digispark Bootloader** and never as **DigiKey**, change the port/hub before changing the code.

Using Arduino IDE instead: open `firmware/Digispark_Ultron/Digispark_Ultron.ino`, select **Digistump AVR → Digispark** (ATtiny85), set **Tools → Clock → 16.5 MHz - For V-USB**, select any COM port, click Upload, and replug when prompted. The “Could not detect the port after the upload” message is normal for Digispark — it has no serial port.

### 3. Run the demo

1. Plug the Digispark into the test PC.
2. Wait ~3 seconds — Notepad opens and the message types itself.
3. The **Unknown USB** warning appears. Click **OK** (response time is measured).
4. Answer the password-awareness question.
5. The HTML report opens automatically.

Files created on the Desktop:

```text
Ultron_log.txt
Ultron_results.csv
Ultron_Report.html
```

### Rehearse without hardware

```powershell
powershell -ExecutionPolicy Bypass -File .\host\Run_Demo.ps1
```

Test the full pipeline without any pop-ups:

```powershell
powershell -ExecutionPolicy Bypass -File .\host\Run_Demo.ps1 -TestMode -NoOpen
```

---

## Repository layout

```text
Ultron-Digispark/
├── firmware/
│   └── Digispark_Ultron/
│       └── Digispark_Ultron.ino     # 3.6 KB sketch, 83 B RAM
├── host/
│   ├── Ultron_Check.ps1             # warning, timer, log, report
│   ├── Deploy_Ultron.ps1            # one-time deployment
│   ├── Run_Demo.ps1                 # manual rehearsal
│   └── Ultron.png                   # report logo
├── tools/
│   └── flash_ultron.ps1             # compile + micronucleus flash
├── docs/
│   ├── STEP_BY_STEP_COMMANDS.txt    # every step + exact command
│   ├── PROJECT_REPORT.md            # final report for submission
│   └── sample/                      # sample log + CSV + HTML report
├── assets/
│   └── Ultron_poster.jpg            # concept visual
├── README.md
└── LICENSE
```

---

## Test results

| Metric | Result |
|---|---|
| Firmware size | **3,612 bytes (54%)** of 6,650 bytes |
| RAM usage | **83 bytes (16%)** of 512 bytes |
| HID compatibility | Windows 10/11, Linux, macOS (no driver) |
| Host dependencies | Windows PowerShell 5.1+, .NET Windows Forms |
| Data stored | Local only — no network calls |
| Password capture | **None** — Yes/No answer only |

A sample report is available at [`docs/sample/Ultron_Report.html`](docs/sample/Ultron_Report.html).

---

## Security and ethics

- Use this only on **your own devices** or with **written authorization** from the organization and participants.
- The warning explicitly states that the test is a simulation.
- The “password test” asks whether the user *would* share a password; it never requests, reads, or stores one.
- No persistence, no privilege escalation, no file collection, no exfiltration.
- The only outputs are `Ultron_log.txt`, `Ultron_results.csv` and `Ultron_Report.html` on the test PC.
- Delete the logs and report after the awareness session if required by your data policy.

---

## Limitations

- The Digispark has no mass storage, so the host script must be deployed once per PC.
- USB keyboard layouts default to **US English**; symbols may differ on other layouts. The message uses mostly plain text to stay portable.
- Notepad and the Run dialog must be available; some locked-down policies disable them.
- BIOS/UEFI is not supported — the OS must be fully booted.
- Some antivirus/EDR products flag HID automation. This is expected; the demo is authorized and local-only.
- The LED is the on-board red LED on pin 1 (common on Digispark clones).
- **USB-C-only laptops:** use a powered USB-C hub/dock with a USB-A port. Phone OTG dongles often power-cycle low-speed V-USB devices; the bootloader may appear while the sketch does not stay connected.
- The firmware disables the watchdog at boot (`.init3`) and feeds it during long delays. If the board resets every ~5 seconds, check the USB power/adapter and connector before changing the sketch.

---

## Team

**Team Ultron — IBA Karachi**

| Name | Roll No. | Role |
|---|---|---|
| _Add name_ | _Add roll no._ | Firmware / HID |
| _Add name_ | _Add roll no._ | Host script / reporting |
| _Add name_ | _Add roll no._ | Testing / documentation |

---

## License

MIT License — free for educational and authorized security-awareness use. See [LICENSE](LICENSE).

**Disclaimer:** This project is for security awareness and education. Do not use it to access, monitor, or damage systems you do not own or have permission to test.
