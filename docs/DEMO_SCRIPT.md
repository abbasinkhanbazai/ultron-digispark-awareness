# ULTRON — 3-minute demo script

**Before the audience arrives**

1. Close Notepad and any unsaved work.
2. Deploy the host files: `powershell -ExecutionPolicy Bypass -File .\host\Deploy_Ultron.ps1`
3. Confirm `C:\Users\Public\Ultron\Ultron_Check.ps1` exists.
4. Keep the Digispark unplugged.

**Demo flow**

| Time | Action | What to say |
|---|---|---|
| 0:00 | Show the Digispark | “This is a $2 microcontroller. It looks like a USB stick, but it can act as a keyboard.” |
| 0:15 | Plug it in | “Watch the red LED — fast blink means alert. Windows sees a normal keyboard; no driver, no warning.” |
| 0:30 | Notepad opens and types | “It opened Notepad and typed this by itself. A real attacker could type commands instead.” |
| 1:00 | Warning dialog appears | “This is our simulated Unknown USB warning. We measure how long the user takes to acknowledge it.” |
| 1:20 | Click OK | “Response time is recorded.” |
| 1:30 | Password question | “Would you refuse to type your Windows password for an unknown USB device? We only record Yes or No — never the password.” |
| 1:50 | Answer Yes (would refuse) | “Correct. That is a PASS.” |
| 2:00 | Report opens | “The report shows hostname, timestamp, response time, pass rate and recommendations.” |
| 2:30 | Show the log | “Everything is local: `Ultron_log.txt`. No network, no exfiltration.” |
| 2:45 | Close | “The lesson: a USB device is not just storage. Never plug in a device you don’t trust.” |

**Talking points**

- USB HID is driverless and trusted by every OS.
- BadUSB abuses that trust; ULTRON demonstrates it safely.
- The tool never captures passwords or reads files.
- The report turns one demo into measurable awareness data.

**If the hardware fails**

- First check the port: use a native USB-A port or a powered USB-C hub/dock. Phone OTG dongles can enumerate the bootloader but power-cycle the board during HID enumeration.
- Run the host-side rehearsal (warning, timer, password question, log, report):
  `powershell -ExecutionPolicy Bypass -File .\host\Run_Demo.ps1`
- For a completely no-hardware run, generate the sample flow without pop-ups:
  `powershell -ExecutionPolicy Bypass -File .\host\Run_Demo.ps1 -TestMode`
  Then show `docs\sample\Ultron_Report.html` and explain the firmware/flash log.
- Do not debug the adapter in front of the audience; switch to the host-side demo and keep the 3-minute flow moving.
