#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="$HOME/Library/Scripts/LilyPondMusicXML"
WORK_DIR="$INSTALL_DIR/work"
SERVICE_DIR="$HOME/Library/Services/LilyPond - Convertir a MusicXML.workflow"

mkdir -p "$WORK_DIR" "$SERVICE_DIR/Contents"

cp "$ROOT_DIR/convert-lilypond-to-musicxml.sh" "$INSTALL_DIR/convert-lilypond-to-musicxml.sh"
chmod +x "$INSTALL_DIR/convert-lilypond-to-musicxml.sh"

if [[ ! -d "$WORK_DIR/oll-core" ]]; then
  git clone https://github.com/openlilylib/oll-core "$WORK_DIR/oll-core"
fi

if [[ ! -d "$WORK_DIR/lilypond-export" ]]; then
  git clone https://github.com/openlilylib/lilypond-export "$WORK_DIR/lilypond-export"
fi

# Compatibility patches for LilyPond 2.26 / Guile 3.
perl -0pi -e 's/\(format "~A\.~A"/(format #f "~A.~A"/g' "$WORK_DIR/lilypond-export/api.scm"
perl -0pi -e 's/\(format "<clef-octave-change>~A<\/clef-octave-change>"/(format #f "<clef-octave-change>~A<\/clef-octave-change>"/g' "$WORK_DIR/lilypond-export/MusicXML.scm"

cat > "$SERVICE_DIR/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>NSServices</key>
  <array>
    <dict>
      <key>NSMenuItem</key>
      <dict>
        <key>default</key>
        <string>LilyPond - Convertir a MusicXML</string>
      </dict>
      <key>NSMessage</key>
      <string>runWorkflowAsService</string>
      <key>NSRequiredContext</key>
      <dict>
        <key>NSApplicationIdentifier</key>
        <string>com.apple.finder</string>
      </dict>
      <key>NSSendFileTypes</key>
      <array>
        <string>public.item</string>
      </array>
    </dict>
  </array>
</dict>
</plist>
PLIST

cat > "$SERVICE_DIR/Contents/document.wflow" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>actions</key>
  <array>
    <dict>
      <key>action</key>
      <dict>
        <key>ActionBundlePath</key>
        <string>/System/Library/Automator/Run Shell Script.action</string>
        <key>ActionName</key>
        <string>Run Shell Script</string>
        <key>ActionParameters</key>
        <dict>
          <key>COMMAND_STRING</key>
          <string>CONVERTER="$HOME/Library/Scripts/LilyPondMusicXML/convert-lilypond-to-musicxml.sh"
LOG="/tmp/lilypond-musicxml-service.log"
: &gt; "$LOG"
ok=0
fail=0

while IFS= read -r f; do
  case "$f" in
    *.ly)
      if "$CONVERTER" "$f" &gt;&gt; "$LOG" 2&gt;&amp;1; then
        ok=$((ok + 1))
      else
        fail=$((fail + 1))
      fi
      ;;
    *)
      echo "Skipped non-LilyPond file: $f" &gt;&gt; "$LOG"
      fail=$((fail + 1))
      ;;
  esac
done

if [ "$fail" -gt 0 ]; then
  osascript -e 'display dialog "No se pudieron convertir uno o más archivos. Revisa /tmp/lilypond-musicxml-service.log" with title "LilyPond a MusicXML" buttons {"OK"} default button "OK"'
elif [ "$ok" -gt 0 ]; then
  osascript -e 'display notification "XML generado junto al archivo .ly" with title "LilyPond a MusicXML"'
fi</string>
          <key>shell</key>
          <string>/bin/bash</string>
          <key>source</key>
          <string>pass input to stdin</string>
        </dict>
        <key>AMAccepts</key>
        <dict>
          <key>Container</key>
          <string>List</string>
          <key>Optional</key>
          <true/>
          <key>Types</key>
          <array>
            <string>com.apple.Automator.fileSystemObject</string>
          </array>
        </dict>
        <key>AMActionVersion</key>
        <string>2.0.3</string>
        <key>AMApplication</key>
        <array>
          <string>Finder</string>
        </array>
        <key>AMProvides</key>
        <dict>
          <key>Container</key>
          <string>List</string>
          <key>Types</key>
          <array>
            <string>com.apple.Automator.nothing</string>
          </array>
        </dict>
        <key>BundleIdentifier</key>
        <string>com.apple.RunShellScript</string>
        <key>Class Name</key>
        <string>RunShellScriptAction</string>
        <key>InputUUID</key>
        <string>8F8B0C7C-2E2F-4C8E-A53F-000000000001</string>
        <key>OutputUUID</key>
        <string>8F8B0C7C-2E2F-4C8E-A53F-000000000002</string>
        <key>UUID</key>
        <string>8F8B0C7C-2E2F-4C8E-A53F-000000000003</string>
      </dict>
    </dict>
  </array>
  <key>AMApplicationVersion</key>
  <string>2.10</string>
  <key>AMDocumentVersion</key>
  <string>2</string>
  <key>workflowMetaData</key>
  <dict>
    <key>inputTypeIdentifier</key>
    <string>com.apple.Automator.fileSystemObject</string>
    <key>outputTypeIdentifier</key>
    <string>com.apple.Automator.nothing</string>
    <key>processesInput</key>
    <integer>1</integer>
    <key>serviceInputTypeIdentifier</key>
    <string>com.apple.Automator.fileSystemObject</string>
    <key>serviceOutputTypeIdentifier</key>
    <string>com.apple.Automator.nothing</string>
    <key>serviceProcessesInput</key>
    <integer>1</integer>
    <key>workflowTypeIdentifier</key>
    <string>com.apple.Automator.servicesMenu</string>
  </dict>
</dict>
</plist>
PLIST

plutil -lint "$SERVICE_DIR/Contents/Info.plist" "$SERVICE_DIR/Contents/document.wflow"

echo "Installed Finder service:"
echo "  $SERVICE_DIR"
echo
echo "If it does not appear immediately, enable it in:"
echo "  System Settings > Keyboard > Keyboard Shortcuts > Services"
