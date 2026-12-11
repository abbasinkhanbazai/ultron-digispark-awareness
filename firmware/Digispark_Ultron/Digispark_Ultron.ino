/*
 * ULTRON - USB HID Security Awareness Test
 * Team Ultron | IBA Karachi
 *
 * Digispark ATtiny85: acts as a USB keyboard, opens Notepad,
 * types the awareness message, then launches the local warning
 * script (C:\Users\Public\Ultron\Ultron_Check.ps1).
 *
 * LED: fast blink = alert on plug | slow blink = idle/normal
 * No data is read, stored or sent by the Digispark.
 */

#include "DigiKeyboard.h"
#include <avr/wdt.h>

// Disable the watchdog before any constructors run. The Digispark
// bootloader can leave it enabled, which resets long-running sketches.
void wdt_init(void) __attribute__((section(".init3")));
void wdt_init(void) {
  MCUSR = 0;
  wdt_disable();
}

const int LED = 1;
bool sent = false;

// Delay in small steps so the watchdog is fed even if WDTON is fused.
void safeDelay(long ms) {
  while (ms > 0) {
    wdt_reset();
    long step = (ms > 100) ? 100 : ms;
    DigiKeyboard.delay(step);
    ms -= step;
  }
}

void line(const __FlashStringHelper *s) {
  DigiKeyboard.print(s);
  DigiKeyboard.sendKeyStroke(KEY_ENTER);
}

void alertBlink() {
  for (byte i = 0; i < 8; i++) {
    digitalWrite(LED, HIGH);
    DigiKeyboard.delay(70);
    digitalWrite(LED, LOW);
    DigiKeyboard.delay(70);
  }
}

void setup() {
  pinMode(LED, OUTPUT);
}

void loop() {
  if (!sent) {
    sent = true;

    safeDelay(2500);            // wait for USB enumeration
    alertBlink();               // red LED alert

    // Open Notepad
    DigiKeyboard.sendKeyStroke(KEY_R, MOD_GUI_LEFT);
    safeDelay(800);
    DigiKeyboard.print(F("notepad"));
    DigiKeyboard.sendKeyStroke(KEY_ENTER);
    safeDelay(3000);            // Notepad launch time

    // Awareness message
    line(F("=== ULTRON SECURITY AWARENESS TEST ==="));
    line(F("Team Ultron | IBA Karachi"));
    line(F(""));
    line(F("This is a simulated unknown USB device."));
    line(F("A real attacker can use a device like this"));
    line(F("to run commands on your computer."));
    line(F(""));
    line(F("NEVER plug in a USB device you found."));
    line(F("NEVER type your password for an unknown device."));
    line(F(""));
    line(F("Your response time is being recorded in"));
    line(F("Ultron_log.txt for this awareness test."));
    line(F(""));
    line(F("A security warning will appear in a moment..."));
    safeDelay(900);

    // Launch the local warning + report script (hidden console)
    DigiKeyboard.sendKeyStroke(KEY_R, MOD_GUI_LEFT);
    safeDelay(800);
    DigiKeyboard.print(F("powershell -NoP -EP Bypass -W Hidden -File C:\\Users\\Public\\Ultron\\Ultron_Check.ps1"));
    DigiKeyboard.sendKeyStroke(KEY_ENTER);
  }

  // Slow blink = normal / idle
  digitalWrite(LED, HIGH);
  DigiKeyboard.delay(150);
  digitalWrite(LED, LOW);
  safeDelay(1850);
}
