# NodLight Push für das iPhone

## Personal Team · Web Push

Der Mac mini muss Nod unter seiner eigenen Tailscale-HTTPS-Adresse auf Port 443 erreichen. Er benötigt Node.js 22+ mit npm, eine angemeldete macOS-Sitzung und Internetzugang. Das iPhone benötigt iOS 16.4 oder neuer. Der native Xcode-Build bleibt unverändert. Dieses Verfahren nutzt eine separate Home-Bildschirm-App. Nachrichten öffnen diese App, Freigaben bleiben in NodLight.

### Auf dem Mac mini

1. Den kompletten Branch `feature/web-push` in einem privaten, dauerhaft verfügbaren Verzeichnis außerhalb synchronisierter Ordner ablegen, z. B. `~/NodLight`. Der Pfad muss für LaunchAgents zugänglich bleiben.
2. `tailscale serve status` prüfen. Nur fortfahren, wenn HTTPS-Port 8443 frei ist. Der vorhandene Nod-Dienst auf 443 bleibt bestehen. Den Zugriff auf 8443 im Tailnet auf eigene Geräte begrenzen.
3. Im Projektordner `cd Push && bash setup.sh` ausführen. Die HTTPS-Adresse des Mac mini und den Nod-Token lokal eingeben. Die Eingabe des Tokens bleibt verborgen. Das Skript installiert die fixierten npm-Pakete, prüft den Nod-Zugriff und richtet den Benutzer-LaunchAgent ein. Es zeigt URL und Kopplungscode an. Bei Bedarf im Push-Ordner mit `node web.mjs code` erneut anzeigen. Niemals Token, Konfiguration oder Code teilen.
4. `tailscale serve --bg --https=8443 http://127.0.0.1:8787` ausführen. Nur Tailscale Serve verwenden. Kein Funnel, keine Routerfreigabe. Bei der macOS-GUI-Version ggf. die Tailscale-CLI aktivieren.

### Auf dem iPhone

1. Mit aktivem Tailscale die vom Skript angezeigte Adresse inklusive `:8443` in Safari öffnen. Teilen → Zum Home-Bildschirm. Falls angeboten, „Als Web-App öffnen“ aktivieren.
2. Das neue Symbol **NodLight Push** öffnen. Den Kopplungscode eingeben, „Verbinden und Test senden“ antippen und Mitteilungen erlauben. Die Testnachricht kontrollieren. Bei fehlendem Banner Mitteilungseinstellungen und Fokus prüfen.
3. iPhone sperren. Mit harmlosen Testdaten eine Aufgabe abschließen, eine Rückfrage und eine Freigabe auslösen. In der nativen App bei Bedarf lokale Hinweise abschalten, um doppelte Meldungen zu vermeiden.

### Betrieb und Datenschutz

- Die Bridge liest alle 15 Sekunden den aktuellen Nod-Zustand und Aufgaben. Sie verarbeitet auch Chatdaten im Speicher. Nur Ereignistypen gehen verschlüsselt an den Web-Push-Dienst. Keine Titel, Chattexte oder Freigabeschaltflächen. Gerät und Zustellzeit können erkennbar sein.
- Beim ersten Abruf werden offene Freigaben und Rückfragen gemeldet. Alte abgeschlossene Aufgaben bleiben still. Fortan zählen auch neu aufgetauchte fertige Aufgaben. Pro Kategorie werden gleichzeitige Ereignisse gebündelt. Eine normale Chatantwort ohne Aufgabe löst keinen Hinweis aus.
- Der Mac muss wach und der Benutzer angemeldet sein. Bei Verbindungsfehlern werden Meldungen erneut versucht. Kurzlebige Zustände zwischen Abrufen können fehlen. Zustellung ist nicht garantiert. Bei abgelaufenem Abo neu koppeln.
- Nur ein iPhone. `~/.nodlight-push` enthält den mächtigen Nod-Token, private Schlüssel, Kopplungscode und Abonnement. Der Zustand enthält gehashte IDs und Status. Ordner privat halten. Diagnose über `tail -n 20 ~/.nodlight-push/errors.log`.
- Stoppen mit `launchctl bootout "gui/$(id -u)/com.armixlabs.nodlight.push"`. Für dauerhaften Stopp zusätzlich `~/Library/LaunchAgents/com.armixlabs.nodlight.push.plist` entfernen und den eigens angelegten Serve-Port mit `tailscale serve --https=8443 off` abschalten. Keine globale Serve-Konfiguration zurücksetzen.
- Gerätewechsel nach Stoppen der Bridge durch Entfernen der Datei `~/.nodlight-push/device` und erneutes Ausführen von setup.sh. Bei kompromittiertem Code auch config entfernen und neu einrichten. Das alte Home-Symbol entfernen und neu hinzufügen.

[WebKit zu iOS Web Push](https://webkit.org/blog/13878/) · [Tailscale Serve](https://tailscale.com/docs/reference/tailscale-cli/serve)

---

# Optionaler Hintergrund-Push · nicht aktiviert

Der private Gerätebuild läuft ohne APNs. Lokale Hinweise sind nur möglich, solange der Client Änderungen im geöffneten Chat erkennt. Für Push ist ein für diese Bundle-ID berechtigtes Apple-Team mit Push-Funktion und APNs-Schlüssel nötig. Kein automatischer Kauf, kein Deployment.

## Aufbau

Die optionale Bridge läuft separat auf einem Mac mit Node.js 22 oder neuer. Sie öffnet keinen eingehenden Port, verändert Nod nicht und fragt mit dem Nod-Token alle 15 Sekunden /api/state und /api/tasks über HTTPS ab. Sie verarbeitet dabei auch Chatdaten im Arbeitsspeicher. Apple erhält den Geräte-Token und den Ereignistyp, keine Nachrichtentexte oder Aufgabentitel. Der erste Abruf meldet offene Freigaben und Rückfragen. Der Status wird neben der Konfiguration gespeichert. Kurzlebige Zustände zwischen Abrufen, unterbrochene Zustellung und Ereignisse während eines Neustarts können verloren gehen. Keine Zustellgarantie.

## Separater Funktionstest

1. Nur für einen dazu berechtigten Build im App-Target „Push Notifications“ ergänzen. Unter Swift Active Compilation Conditions zusätzlich NODLIGHT_PUSH setzen. Den normalen Personal-Team-Test ohne diese Optionen belassen.
2. App auf dem iPhone starten. Einstellungen → Apple Push → Gerät registrieren. Die App zeigt den Geräte-Token nur für die manuelle Einrichtung. Nicht im Chat oder Vault teilen. Bei Tokenwechsel neu übertragen. Lokale Hinweise abschalten, um doppelte Hinweise zu vermeiden.
3. Auf dem Mac außerhalb von synchronisierten Ordnern eine private JSON-Datei anlegen. Bei abweichender Bundle-ID das Feld `topic` ergänzen.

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
