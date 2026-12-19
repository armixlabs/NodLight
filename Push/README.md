# Optionaler Hintergrund-Push · nicht aktiviert

Der private Gerätebuild läuft ohne APNs. Lokale Hinweise sind nur möglich, solange der Client Änderungen im geöffneten Chat erkennt. Für Push ist ein für diese Bundle-ID berechtigtes Apple-Team mit Push-Funktion und APNs-Schlüssel nötig. Kein automatischer Kauf, kein Deployment.

## Aufbau

Die optionale Bridge läuft separat auf einem Mac mit Node.js 22 oder neuer. Sie öffnet keinen eingehenden Port, verändert Nod nicht und fragt mit dem Nod-Token alle 15 Sekunden /api/state und /api/tasks über HTTPS ab. Sie verarbeitet dabei auch Chatdaten im Arbeitsspeicher. Apple erhält den Geräte-Token und den Ereignistyp, keine Nachrichtentexte oder Aufgabentitel. Der erste Abruf setzt den Ausgangszustand. Kurzlebige Zustände zwischen Abrufen, unterbrochene Zustellung und Ereignisse während eines Neustarts können verloren gehen. Keine Zustellgarantie.

## Separater Funktionstest

1. Nur für einen dazu berechtigten Build im App-Target „Push Notifications“ ergänzen. Unter Swift Active Compilation Conditions zusätzlich NODLIGHT_PUSH setzen. Den normalen Personal-Team-Test ohne diese Optionen belassen.
2. App auf dem iPhone starten. Einstellungen → Apple Push → Gerät registrieren. Die App zeigt den Geräte-Token nur für die manuelle Einrichtung. Nicht im Chat oder Vault teilen. Bei Tokenwechsel neu übertragen. Lokale Hinweise abschalten, um doppelte Hinweise zu vermeiden.
3. Auf dem Mac außerhalb von synchronisierten Ordnern eine private JSON-Datei anlegen. Nur folgende Felder verwenden.

```json
{
  "host": "https://nod.example.invalid",
  "nodToken": "TESTWERT",
  "keyFile": "/privater/pfad/AuthKey.p8",
  "team": "TEAMID0000",
  "keyId": "KEYID00000",
  "device": "HEX_TOKEN",
  "environment": "sandbox"
}
```

Der Host ist die HTTPS-Basisadresse ohne abschließenden Schrägstrich. Config und Schlüssel mit Dateimodus 600 schützen. Konfiguration und Schlüssel nie in App, ZIP oder Repository aufnehmen. Der Nod-Token kann weitreichende Rechte besitzen. Ausschließlich privat auf einem vertrauenswürdigen Rechner einsetzen.

4. Im Ordner Push mit `node test.mjs` die lokale Logik prüfen. Mit `node bridge.mjs /privater/pfad/config.json` manuell im Vordergrund starten. Für den Xcode-Entwicklungsbuild Sandbox verwenden. Nach dem ersten Abruf eine harmlose Testaufgabe beenden und den Hinweis bei gesperrtem iPhone prüfen. Mit Ctrl+C beenden. Kein automatischer Start. Bei abgelaufenen Tokens Konfiguration erneuern. Für einen abweichenden App-Identifier muss auch das APNs-Topic angepasst werden.

[Apple APNs](https://developer.apple.com/documentation/usernotifications/sending-notification-requests-to-apns)
