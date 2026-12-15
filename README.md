# 2Takt Mix

Mischungsrechner für Zweitakt-Motoren ohne Ölpumpe – iOS-App in SwiftUI mit Liquid Glass, dunklem und hellem Modus und deutscher Oberfläche.

- Vorgaben 1:25, 1:33, 1:40, 1:50, 1:66 und 1:100, jeweils mit Ölanteil in Prozent
- Eigene Mischungen mit Namen anlegen, bearbeiten und löschen (1:2 bis 1:500)
- Bis zu vier Favoriten, die vorn in der Mischungsleiste stehen
- Behälter mit Name, Kapazität und Füllstand-Regler (5-L- und 20-L-Kanister, 10-L-Mischkanne, Piaggio Sfera) – ein Tipp übernimmt die Restmenge in den Rechner
- Verlauf bestätigter Gemische, nach Tagen gruppiert, mit Wiederverwenden, Wischen zum Löschen samt Rückgängig und „Alle löschen“ im Menü
- Öl-Tabelle mit allen Verhältnissen für 1 bis 20 Liter, aktuelle Mischung hervorgehoben, Zellen übernehmen Mischung und Menge in den Rechner
- Rechnen in beide Richtungen: Benzin → Öl und Öl → Benzin
- Metrisch (Liter/ml) und US (Gallone/fl oz)
- Die letzte Auswahl bleibt über einen Neustart erhalten

## Unsigned IPA

Der Workflow `.github/workflows/build-ipa.yml` baut die App auf jedem Push auf `main`, bei Pull Requests und manuell über **Actions → Build unsigned IPA → Run workflow**.

Der Job erzeugt einen Archiv-Build für `generic/platform=iOS` ohne Codesigning und verpackt ihn als `2TaktMix-unsigned.ipa` (`Payload/2Takt-mische.app`). Die IPA liegt als Artifact `2TaktMix-unsigned-ipa` am Workflow-Lauf bereit. Wird ein Tag `v*` gepusht, wird die IPA zusätzlich an ein GitHub-Release angehängt.

Weil die IPA nicht signiert ist, muss sie vor dem Installieren mit einem Sideloading-Werkzeug wie AltStore oder Sideloadly mit dem eigenen Apple-Account signiert werden.

## Projektdaten

| | |
|---|---|
| Bundle-ID | `de.cryzux.taktmix` |
| Anzeigename | 2Takt Mix |
| Version | 1.0 (Build 1) |
| Minimum | iOS 26.0 (iPhone und iPad) |
| Schema | `2takt-mische` |

Lokaler Build ohne Signatur:

```sh
xcodebuild archive \
  -project 2takt-mische.xcodeproj \
  -scheme 2takt-mische \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/2TaktMix.xcarchive \
  CODE_SIGNING_ALLOWED=NO
```
