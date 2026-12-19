# ARMIX Labs · Prüfliste vor Freigabe

Version 1.0 (Build 11) wurde auf einem iPhone mit Tailscale getestet. Die folgenden Punkte dienen der Prüfung eigener Builds.

## Bereits geprüft

- Swift-Parser für App und Share-Extension, Sprachwahl, Markdown, Abschluss- und verspätete Ereignisse, fehlende Abschlussereignisse und getrennte Antworten mit ähnlichem Text.
- Testdaten für Freigaben, Nachrichtenformat, HTTPS-Adressprüfung und Übergänge der optionalen Benachrichtigungs-Bridge. Die Netzwerkmodelle wurden unter Linux ohne die iOS-spezifischen Methoden kompiliert. Keine echten Konten oder Serveranfragen.
- Die plausible Ursache der Doppelanzeige aus Bild 620 war eine übrig gebliebene Live-Vorschau. Echte Duplikate mit unterschiedlichen Server-IDs bleiben sichtbar. Niemals Nachrichten aufgrund ihres Textes aus dem Verlauf löschen.

## Vor dem nächsten Gerätetest

- [ ] Auf dem Mac aus dem Projektordner `bash Tests/check.sh` ausführen. In Xcode beide Targets mit dem eigenen Team signieren. Lokale Tests des optionalen Push-Helfers benötigen Node. Der Apple-Build ist hier noch ungeprüft.
- [ ] Ohne Server Demo sowie Deutsch und Englisch kontrollieren. Auf kleinen Displays große Schrift, VoiceOver, Bewegung reduzieren, Tastatur, Plus-Menü und sechs Zeilen prüfen.
- [ ] Testinstanz ohne externe Folgen verwenden. Zwei schnelle Anfragen wie in 620, identische Antworten in unterschiedlichen Turns und einen Netzwechsel erzeugen. App und Webverlauf vergleichen. Kein zweiter POST ohne Bedienung. Unklaren Versand zuerst serverseitig kontrollieren.
- [ ] Dashboard und Freigaben mit Testdaten prüfen. Bei verändertem Entwurf, abgelaufener ID oder fehlendem Ziel muss eine Zustimmung scheitern. Stopp nur mit Testaufgabe prüfen. E-Mail-Versand muss auf dem Server ausschließlich nach Entwurf und persönlicher Freigabe möglich sein.
- [ ] Aufnahme mit abgelehntem Mikrofon, Unterbrechung, fünf Minuten, Mobilfunkwechsel und fehlender Transkription testen. Wiedergabe, Vorlesen und Abbruch bei Sperre prüfen.
- [ ] Face ID einschließlich Abbruch, Gerätecode, App-Umschalter, offene Vorschau, Tokenlöschung und separate Erweiterung prüfen. Sperre beendet die Sitzung. Einen laufenden Serverauftrag beendet sie nicht.
- [ ] Dateigrößen, Speicherverbrauch, Hintergrundwechsel und temporäre Dateien messen. Lokale Hinweise und optional APNs separat testen.

## Vor App Store oder TestFlight

- [ ] Release-Archiv in Xcode erstellen, validieren und auf weiteren Geräten testen. Serverkompatibilität und Wiederholungslogik prüfen. Sicherheit und Datenschutz inklusive tatsächlicher Modellanbieter, Mikrofon, Server-Logs und Share-Extension bewerten.
- [ ] PrivacyInfo.xcprivacy enthält einen Ausgangseintrag für eigene App-Einstellungen. Xcode-Datenschutzbericht, erforderliche API-Begründungen, Datenerhebung, Datenschutzerklärung, Support-URL, Namensrechte, Screenshots und Review-Zugang mit Demo-Daten abschließend prüfen.
- [ ] Push nur bei geeigneter Signierung und geprüftem Betrieb aktivieren. Der optionale Helfer ist für ein einzelnes Gerät ausgelegt. Keine öffentliche Mehrbenutzer-Infrastruktur.
- [ ] Vor Kosten, externer Verteilung oder Veröffentlichung die erforderlichen Freigaben einholen.

1.1: Widgets, Siri-Kurzbefehle und Live Activities.
