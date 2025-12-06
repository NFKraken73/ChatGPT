# Ultimate Production Debugger Toolkit

Dieses Repository stellt den **Ultimate Production Debugger** jetzt als Ein-Datei-Batch bereit. Du kopierst lediglich den Inhalt von `UltimateProductionDebuggerInstallBatch.ps1` in eine PowerShell-Sitzung, und das Skript schreibt automatisch die komplette Debugger-Datei an den gewünschten Pfad.

## So funktioniert der Ein-Datei-Installer

1. Öffne PowerShell (5.1 oder 7). Das Installationsskript funktioniert in beiden Hosts.
2. Füge den kompletten Inhalt von `UltimateProductionDebuggerInstallBatch.ps1` ein (oder führe ihn direkt mit `pwsh -File` aus).
3. Standardmäßig wird der Debugger nach `C:\Users\Tim\Desktop\Windows PowerShell-Skript (neu) (2).ps1` geschrieben. Das Ziel kannst du mit `-TargetPath` anpassen.
4. Besteht bereits eine Datei am Ziel, legt der Installer automatisch eine Sicherung mit Zeitstempel an (`*.bak`). Mit `-NoBackup` lässt sich dieses Verhalten deaktivieren.
5. Mit `-Launch` wird der Ultimate Production Debugger nach der Installation sofort gestartet.

Während der Installation informiert dich der Batch über alle Schritte (Verzeichnisanlage, Sicherungen, Schreibvorgang). Fehler werden im PowerShell-Stil, aber mit erweiterten Details gemeldet.

## Enthaltener Skriptinhalt

Der hier eingebettete Debugger entspricht 1:1 der Datei `UltimateProductionDebugger.ps1`. Du erhältst damit die vollständige GUI, alle 32 Analysefunktionen, den PowerShell-7-Bootstrap sowie die detaillierten Fehlerberichte. Änderungen am Debugger nimmst du wie gewohnt direkt in `UltimateProductionDebugger.ps1` vor und führst anschließend erneut den Installer aus, um sie auf deinem System zu deployen.

## Direkt ausführen

Nach der Installation kannst du den Debugger starten, indem du einfach

```powershell
pwsh -File 'C:\Users\Tim\Desktop\Windows PowerShell-Skript (neu) (2).ps1'
```

ausführst (oder dein konfiguriertes Ziel). Startest du das Skript versehentlich aus Windows PowerShell 5.1, sorgt der integrierte Bootstrap dafür, dass automatisch eine PowerShell-7-Instanz geöffnet wird – inklusive präziser Fehlermeldung, falls PowerShell 7 nicht gefunden wird.

## Anpassungen für zukünftige Batches

Jeder weitere Patch, den du verteilst, kann nun denselben Ansatz nutzen: Der Batch enthält sowohl den Installer als auch den kompletten Skriptinhalt. So erhältst du immer eine einzelne Datei, die sich zuverlässig in dein Zielverzeichnis einspielt.
