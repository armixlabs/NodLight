# NodLight 1.0 · Build 11 · iOS 17+

© 2026 [ARMIX Labs](https://armixlabs.com/). Xcode 16 oder neuer. Keine externen Pakete im iOS-Projekt.

| Anmeldung | Fotochat | Sprachnachricht |
| :---: | :---: | :---: |
| [<img src="docs/screenshots/login.webp" width="245" alt="Server und Token mit optionalem iOS-Schlüsselbund">](docs/screenshots/login.webp) | [<img src="docs/screenshots/thinking.webp" width="245" alt="Nod beschreibt ein Foto und zeigt den Arbeitsstatus">](docs/screenshots/thinking.webp) | [<img src="docs/screenshots/working-audio.webp" width="245" alt="Nod verarbeitet eine M4A-Sprachnachricht">](docs/screenshots/working-audio.webp) |

## Erster Start mit der endgültigen Bundle-ID

iOS behandelt diese Version als eigene App. Server, Token und Einstellungen aus der Testinstallation werden nicht automatisch übernommen. Gib die HTTPS-Basisadresse einmal neu ein. Gültige Adressen bleiben auch ohne Anmeldung lokal gespeichert. Das Leeren des Felds entfernt die Adresse. Der Token bleibt optional im Schlüsselbund und kann vor dem Leeren über „Gespeicherten Token löschen“ entfernt werden. Die Teilen-Erweiterung hat einen getrennten Speicher. Bei aktivierter Push-Option muss das Gerät für die neue App registriert werden.

## Sprache und Design

Unter **Einstellungen** auf der Startseite oder im Dashboard die Sprache und das Design wählen. Automatisch richtet sich nach der ersten iPhone-Sprache. Deutsch oder English überschreibt diese Wahl. Der Sprachdialog nutzt die gewählte Vorlesesprache. Chatverlauf, Serverinhalte, Systemdialoge und von iOS lokalisierte Push-Texte werden dadurch nicht übersetzt.

**NodLight Dunkel** ist voreingestellt. **Nod Hell** kombiniert Weiß, Schwarz, Hellgrau und Rosa mit dunkelroten Akzenten. Die Vorschau zeigt beide Sprechblasen. Das App-Icon bleibt gleich. Die Teilen-Erweiterung hat wegen getrennter Datenbereiche eigene Einstellungen. Beide speichern die Auswahl lokal.

## Neu auf dem iPhone

- **Anmelden** öffnet den Chat. Das Eingabefeld wächst bis sechs Zeilen. Während Nod arbeitet, erscheinen drei Punkte und ggf. ein Schritt aus Nod. Die Vorschau wird mit den gespeicherten Stream- und Turn-IDs abgeglichen.
- **Checkliste oben rechts** öffnet das Dashboard mit Aktivität, Aufgaben, Rückfragen und Freigaben aus dem geladenen Chat. Zum Stoppen eine Aufgabe aufklappen. Neue Aufgaben als Entwurf in den Chat übernehmen und selbst absenden. Nod entscheidet über das Anlegen. Aufgabentitel und Ergebnisse bleiben im Original.
- **Freigaben** zeigen die von Nod bereitgestellten Felder und den Entwurf. Nur vollständig dargestellte Entwürfe mit Ziel lassen sich bestätigen. Bei fehlender Vorschau direkt in Nod prüfen. Zustimmung erfordert eine Bestätigung am Gerät. Der Server erhält die konkrete Freigabe-ID und entscheidet über die Ausführung. Keine pauschale Freigabe. Die App kann serverseitige Regeln nicht ersetzen.
- **Mikrofon** neben dem leeren Textfeld antippen. Bis fünf Minuten aufnehmen, übernehmen, optional anhören und separat senden. Die Aufnahme geht an /api/messages/audio. Die Transkription muss in Nod verfügbar sein. Keine automatische Übertragung beim Stoppen.
- **Logo oben antippen** schaltet den Sprachdialog ein oder aus. Du startest und sendest jede Aufnahme selbst. Die passende Textantwort liest das iPhone vor. Kein dauerhaft offenes Mikrofon. Im Hintergrund endet der Dialog. „Bewegung reduzieren“ beruhigt die Animationen.
- **Einstellungen** auf der Startseite enthalten die optionale App-Sperre mit Face ID bzw. Gerätecode und lokale Benachrichtigungen. Bei aktiver Sperre endet beim Wechsel in den Hintergrund die Sitzung samt ungesendetem Entwurf. Die Erweiterung verlangt eine Gerätebestätigung beim Laden des gespeicherten Tokens.
- Für Hintergrund-Push siehe Push/README.md. Standardmäßig deaktiviert. Installation auf dem Mac mini ist für den normalen Test nicht nötig.
- Vor einer Veröffentlichung RELEASE.md abarbeiten. Widgets, Siri und Live Activities sind für 1.1 vorgesehen.


## Auf dem MacBook

1. ZIP in einen eigenen Ordner entpacken. NodLight.xcodeproj öffnen. Das Schema **NodLight** wählen. Optional aus dem entpackten Projektordner im Terminal mit `bash Tests/check.sh` die Swift-Tests und den unsignierten Simulator-Build ausführen.
2. Für den ersten Versuch einen iPhone-Simulator wählen und ⌘R drücken. „Demo“ rechts neben „Anmelden“ öffnen. Überschrift, Hervorhebung, Tabelle, Codeblock, Testbild und Hörprobe prüfen. Über die Büroklammer ein Testbild auswählen, Vorschau öffnen, entfernen und simuliert senden. Kamera und Teilen separat am Gerät testen.
3. Unter Settings → Accounts die Apple-ID hinterlegen. Die Bundle-IDs com.armixlabs.NodLight und com.armixlabs.NodLight.Share sind bereits für Debug und Release gesetzt.
4. Unter TARGETS für **NodLight** und **NodLightShare** jeweils Signing & Capabilities → Automatically manage signing und dasselbe Personal Team auswählen. Keine App Group einrichten.
5. iPhone per USB verbinden, entsperren und dem Mac vertrauen. Falls angefordert, auf dem iPhone Einstellungen → Datenschutz & Sicherheit → Entwicklermodus einschalten, Gerät neu starten und bestätigen. In Xcode das iPhone als Ziel auswählen, Schema NodLight starten (⌘R). Beim kostenlosen Personal Team nach Ablauf der siebentägigen Signierung erneut mit Xcode starten.

[Apple zur Mitgliedschaft](https://developer.apple.com/help/account/basics/about-your-developer-account) · [Entwicklermodus](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device)

## Test mit Nod

Nur eine isolierte Testinstanz ohne externe Aktionen und einen Testtoken verwenden. Tailscale einschalten und die HTTPS-Basisadresse ohne Pfad und NOD_AUTH_TOKEN eingeben. Keine Freigabe am Router. Die Teilen-Erweiterung hat einen eigenen Schlüsselbundbereich. Das Senden startet echte Nod-Aufträge. Je nach Serverkonfiguration können Daten zum Modellanbieter gelangen. Freigaberegeln gehören auf den Server. Kein E-Mail-Versand ohne vorherigen Entwurf und ausdrückliche Freigabe der verantwortlichen Person.

### 0.4 · Chat

- Eine längere Antwort mit Überschrift, Fett- und Kursivschrift, HTTPS-Link, Liste, Codeblock und einfacher Markdown-Tabelle anfordern. Während der Übertragung erscheint Rohtext, danach die formatierte Antwort. Kein vollständiger Markdown-Dialekt. Nur HTTPS-Links sind anklickbar.
- Während der Antwort WLAN ausschalten und über Mobilfunk mit Tailscale fortfahren. Danach sperren und wieder entsperren. Prüfen, ob der endgültige Verlauf mit dem Webclient übereinstimmt. Bereits verpasste Textstücke können erst in der fertigen Nachricht sichtbar werden.
- SSE über /api/events. Wiederverbindung nach 1 bis 30 Sekunden, automatischer Neuaufbau bei Netzwechsel und Rückkehr in die App. Zusätzlicher Zustandsabruf nach 25 Sekunden, ohne Stream nach 4 Sekunden, bei Abruffehler nach 8 Sekunden. Keine Hintergrundzustellung.
- Beim Versand Netz trennen. Im offenen Chat bleibt die Nachrichten-ID bei manueller Wiederholung erhalten. Zuerst Verlauf prüfen. Kein automatischer Neuversand. Entwürfe überstehen keinen App-Neustart.

### 0.5 · Medien und Teilen

- Rundes Plus → Kamera, Fotomediathek oder Dateien. Erst „Senden“ überträgt den Anhang. Kamera und Fotos werden als JPEG übernommen. Für Originaldateien den Dateidialog verwenden. Haupt-App maximal eine Datei bis 90 MiB. Große Uploads brauchen zusätzlich RAM.
- Im verbundenen Chat das Ordnersymbol öffnen. Serverweite Nod-Dateiliste durchsuchen, weitere Seiten laden, Bild oder PDF antippen, Audio abspielen, sichern oder teilen. Die Bibliothek zeigt die jeweils aktuelle Version der von Nod gelisteten Dateien.
- In Safari, Fotos oder Dateien → Teilen → ggf. Mehr → NodLight. Ein Link, ein Text oder eine Datei bis 8 MiB. Nur Testmaterial nutzen. Beim ersten Mal Adresse und Testtoken separat eingeben. Speicherung im Schlüsselbund ist optional. Der Host bleibt in der Erweiterung gespeichert. Beim nächsten Aufruf Token für die Adresse laden. „Schließen“ bricht vor dem Senden ab. „An aktuellen Nod-Chat senden“ übermittelt den Entwurf direkt an Nod. Bei unklarer Zustellung den Verlauf prüfen, bevor erneut geteilt wird.
- Im Simulator und auf dem iPhone auch verweigerte Kamerafreigabe, abgebrochene Auswahl und ungültige Anmeldung testen. Die Offline-Demo sendet nichts. Die Teilen-Erweiterung ist ein separater Zugang.

## Prüfstand

Referenz [Nod-Webschnittstelle](https://github.com/n8n-io/nod/tree/0e04b9c609823b5c6092ea695623b1bbf8008700). Keine Serveränderungen. Die lokal installierte Revision ist unbestätigt. Swift-Parser und ausführbare Tests für Stream und Markdown unter Linux erfolgreich. iOS-Typprüfung, Signierung, Gerätetest und End-to-End-Test mit Nod stehen aus.

### 0.5.1 · Sprache
Die erste bevorzugte Sprache entscheidet beim Start. Deutsch einschließlich Österreich und Schweiz ergibt Deutsch, jede andere Sprache Englisch. Zum Test die App und die Teilen-Erweiterung nach dem Wechsel neu öffnen. Auch Französisch vor Deutsch testen. Die Kameraabfrage, die Fotoauswahl und weitere Systemdialoge steuert iOS. Inhalte aus Nod werden unverändert angezeigt.

## Lizenz und Haftung

Der Quellcode steht unter [Apache 2.0](LICENSE). Die Software wird im vorhandenen Zustand ohne freiwillige Gewährleistungs- oder Supportzusagen angeboten. Zwingende gesetzliche Ansprüche bleiben unberührt. Siehe [Haftungshinweise](DISCLAIMER.md).
