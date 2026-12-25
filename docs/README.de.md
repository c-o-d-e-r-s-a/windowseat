# WindowSeat

[English](../README.md) · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md) · [Français](README.fr.md) · **Deutsch** · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md) · [Bahasa Indonesia](README.id.md) · [Türkçe](README.tr.md)

> Maschinelle Übersetzung, noch nicht von Muttersprachlern geprüft. Die englische Version ([README.md](../README.md)) ist das Original.

**Jedes Mal ein neuer Anblick.**

WindowSeat gibt Ihrem Windows-Desktop einen bewegten Hintergrund (ein kurzes Video in Endlosschleife, zum Beispiel ein Zug im Sonnenuntergang oder Schnee, der auf einen See fällt) und wechselt ihn automatisch für Sie. Jeder Hintergrund wird einmal gezeigt, bevor sich einer wiederholt.

> **Status: Entwicklung abgeschlossen.** Version 1 ist im [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J) und auf der [Releases-Seite](../../../releases) verfügbar. Die Version für winget wird noch geprüft.

---

## Was Sie brauchen

- Einen Computer mit **Windows 10 oder Windows 11**
- Eine Internetverbindung **nur während der Installation**. Danach funktioniert alles offline.

WindowSeat nutzt die kostenlose App [Lively Wallpaper](https://github.com/rocksdanister/lively), um die Videos abzuspielen. Wenn Sie sie nicht haben, öffnet WindowSeat seine Seite im [Microsoft Store](https://apps.microsoft.com/detail/9ntm2qc6qws7), damit Sie es installieren können.

## Installieren

Wählen Sie einen Weg. Alle drei sind kostenlos und liefern dieselbe App.

- **Microsoft Store** (am einfachsten): Öffnen Sie WindowSeat im [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J) und klicken Sie auf **Herunterladen**.
- **winget**: Öffnen Sie das Terminal und geben Sie `winget install SaadAgaria.WindowSeat` ein. *(Wird noch geprüft. Noch nicht verfügbar.)*
- **Download**: Laden Sie **`Windowseat-Setup.exe`** von der [Releases-Seite](../../../releases) herunter und doppelklicken Sie darauf.
  - Wenn Windows *„Der Computer wurde durch Windows geschützt“* meldet, klicken Sie auf **Weitere Informationen** und dann auf **Trotzdem ausführen**. Diese Meldung erscheint bei neuen Apps, die noch nicht weit bekannt sind. Sie können den gesamten Code von WindowSeat auf dieser Seite lesen.

Sie brauchen kein Administrator-Kennwort.

Wenn Sie WindowSeat zum ersten Mal öffnen, fragt ein Willkommensbildschirm zwei Dinge:

1. **Wann soll Ihr Hintergrund wechseln?**
2. **Starter-Paket mit Hintergründen herunterladen?** Es ist eine kostenlose Sammlung gemeinfreier Hintergründe (die Größe steht neben dem Kästchen). Das Kästchen ist zuerst nicht angehakt: Setzen Sie den Haken, wenn Sie diese Hintergründe möchten. Wenn Sie nur Ihre eigenen Videos nutzen wollen, lassen Sie es leer.

Klicken Sie auf **Starten**, und Ihr erster Hintergrund erscheint.

## Die WindowSeat-App

Öffnen Sie **WindowSeat** im Startmenü. Alles ist an einem Ort:

- **Hintergründe**: Sehen Sie alle Hintergründe in Ihrem Ordner, zeigen Sie eine Vorschau an und setzen Sie den gewünschten sofort.
- **Einstellungen**: Wählen Sie, wann und wie die Hintergründe wechseln.
- **Weitere Hintergründe finden**: gute Websites und meine eigenen Empfehlungen.
- **Info**: Version, Danksagung und Lizenz.

Sie müssen die App nicht geöffnet lassen. Die Hintergründe wechseln weiter, nachdem Sie sie geschlossen haben.

## Wählen, wann er wechselt

Gehen Sie in der App zu **Einstellungen** und wählen Sie eine Option:

| Option | Was passiert |
|---|---|
| **Wenn ich meinen Computer aufwecke oder entsperre** *(Standard)* | Ein neuer Hintergrund, wenn Sie den Computer einschalten, aufwecken oder entsperren |
| **Einmal am Tag** | Ein neuer Hintergrund pro Tag |
| **Alle paar Stunden** | Sie wählen die Anzahl der Stunden |
| **Nur wenn ich den Computer starte** | Ein neuer Hintergrund nur nach der Anmeldung |
| **Nie (ich wechsle selbst)** | Nutzen Sie **Hintergrund jetzt wechseln**, wann Sie möchten |

Um die automatischen Wechsel eine Zeit lang zu stoppen, wählen Sie **Nie (ich wechsle selbst)**. Wenn Sie sie wieder möchten, wählen Sie Ihre gewohnte Option und klicken Sie auf **Speichern**.

## Hintergründe hinzufügen oder entfernen

- **Eigene hinzufügen:** Klicken Sie in der App auf **Meinen Hintergrund-Ordner öffnen** und legen Sie Videodateien (`.mp4`, `.webm`) hinein. WindowSeat findet sie automatisch.
- **Einen entfernen:** Löschen Sie ihn aus diesem Ordner.
- **Alle Starter-Hintergründe entfernen:** Löschen Sie den Ordner **Starter pack**.
- **Die Starter-Hintergründe später holen:** Klicken Sie auf der Seite Hintergründe der App auf **Start-Hintergründe herunterladen**.

## Weitere Hintergründe finden

Öffnen Sie in der App **Weitere Hintergründe finden** oder öffnen Sie diese Seiten (auf Englisch):

- [Beste Websites für Hintergründe](wallpaper-sites.md): gute Orte zum Herunterladen von Live-Hintergründen und wie Sie dabei sicher bleiben.
- [Meine Empfehlungen](my-recommendations.md): meine liebsten Live-Hintergründe, jeweils mit Link zur Seite, auf der Sie sie herunterladen können.

Laden Sie ein Video herunter und legen Sie es in Ihren Hintergrund-Ordner. Mehr ist nicht nötig.

## Sofort wechseln

- Klicken Sie in der App oder im Startmenü auf **Hintergrund jetzt wechseln**, oder
- drücken Sie **Strg + Alt + W**.

## Barrierefreiheit

- Sie können WindowSeat vollständig mit der Tastatur bedienen.
- Es funktioniert mit der Windows-Sprachausgabe (Narrator) und anderen Screenreadern. Getestet wurde nur mit Narrator.
- Es folgt dem Hochkontrast-Modus von Windows und unterstützt Sprachen mit Schreibrichtung von rechts nach links. Getestet wurde Arabisch.
- Es gibt 13 Sprachen.
- Die Videovorschau dient nur zum Ansehen. Alles, was sie zeigt, können Sie auch über die Liste und die Schaltflächen tun.
- Drücken Sie überall **Strg + Alt + W**, um den Hintergrund zu wechseln.

## Deinstallieren

Öffnen Sie in Windows **Einstellungen → Apps → Installierte Apps**, suchen Sie **WindowSeat** und klicken Sie auf **Deinstallieren**. WindowSeat entfernt alles, was es hinzugefügt hat. Lively Wallpaper bleibt installiert; Sie können es auf dieselbe Weise entfernen, wenn Sie möchten.

## Ihre Privatsphäre

- WindowSeat **verbindet sich nie von selbst mit dem Internet**. Es gibt keine Konten, keine Werbung, keine Nachverfolgung und keine Update-Prüfung.
- Es geht nur in einem Fall online, und nur wenn Sie zustimmen: um das Starter-Paket von der GitHub-Seite dieses Projekts herunterzuladen.
- **Lively Wallpaper holen** öffnet die Microsoft-Store-Seite von Lively im Browser. WindowSeat installiert Lively nicht für Sie.
- Das Starter-Paket wird vor dem Entpacken mit einem Fingerabdruck (SHA256) geprüft. Stimmt er nicht genau überein, wird das Paket gelöscht. So erhalten Sie nur die Dateien, die wir veröffentlicht haben.
- Ihre Hintergründe und Einstellungen bleiben auf Ihrem Computer.
- Es läuft nur mit Ihrem Benutzerkonto, nie als Administrator.
- Wenn Sie über den Microsoft Store oder winget installieren, können diese WindowSeat für Sie aktualisieren. Das macht der Store oder winget, nicht WindowSeat.
- Lively Wallpaper ist eine eigene App mit eigener Update-Prüfung. Details finden Sie auf [der Seite von Lively](https://github.com/rocksdanister/lively).

## Fragen

**Macht es meinen Computer langsam oder verbraucht es Akku?**
Lively pausiert das Video, wenn ein Spiel oder eine Vollbild-App geöffnet ist, und Sie können in den Einstellungen von Lively festlegen, dass es im Akkubetrieb pausiert. WindowSeat selbst läuft nur etwa eine Sekunde, wenn es den Hintergrund wechselt. Die App läuft nur, solange Sie sie geöffnet haben.

**Ich habe zwei Bildschirme. Was passiert?**
Sie können auf jedem Bildschirm denselben Hintergrund zeigen oder auf jedem einen anderen (in den Einstellungen).

**Kann ich meine eigenen Fotos verwenden?**
Ja. Bilder und GIFs funktionieren auch, solange Lively sie abspielen kann.

## Mitmachen

Übersetzungen, Hintergrund-Vorschläge und Fehlerberichte sind willkommen. Siehe [CONTRIBUTING.md](../CONTRIBUTING.md) (auf Englisch). Am einfachsten helfen Sie, indem Sie die Übersetzung Ihrer eigenen Sprache prüfen.

## Danksagung

- Erstellt von **Saad Agaria**.
- Die Wiedergabe der Hintergründe übernimmt [Lively Wallpaper](https://github.com/rocksdanister/lively) von rocksdanister.
- Jeder Hintergrund im Starter-Paket ist gemeinfrei. Autor und Quelle jedes Hintergrunds stehen in [`packs/starter/pack.csv`](../packs/starter/pack.csv) und in `credits.txt` in Ihrem Ordner Starter pack.
- Die Hintergründe auf den Empfehlungsseiten gehören ihren Urhebern und sind nicht in WindowSeat enthalten.

## Lizenz

Der Code von WindowSeat steht unter der [Apache-2.0-Lizenz](../LICENSE). Die Danksagung steht in [NOTICE](../NOTICE).
