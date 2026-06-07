#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
if [[ -d "$SCRIPT_DIR/work/oll-core" && -d "$SCRIPT_DIR/work/lilypond-export" ]]; then
  OLL_PARENT="$SCRIPT_DIR/work"
else
  OLL_PARENT="$PROJECT_DIR/work"
fi
CACHE_DIR="${TMPDIR:-/tmp}/lilypond-musicxml-cache"

mkdir -p "$CACHE_DIR/xdg"
export XDG_CACHE_HOME="$CACHE_DIR/xdg"

if [[ ! -d "$OLL_PARENT/oll-core" || ! -d "$OLL_PARENT/lilypond-export" ]]; then
  echo "Missing openlilylib folders."
  echo "Expected:"
  echo "  $OLL_PARENT/oll-core"
  echo "  $OLL_PARENT/lilypond-export"
  exit 1
fi

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 path/to/file.ly [more-files.ly ...]"
  exit 1
fi

if [[ -n "${LILYPOND:-}" ]]; then
  LILYPOND_BIN="$LILYPOND"
elif command -v lilypond >/dev/null 2>&1; then
  LILYPOND_BIN="$(command -v lilypond)"
elif [[ -x "/Applications/lilypond-2.26.0/bin/lilypond" ]]; then
  LILYPOND_BIN="/Applications/lilypond-2.26.0/bin/lilypond"
elif [[ -x "/Applications/LilyPond.app/Contents/Resources/bin/lilypond" ]]; then
  LILYPOND_BIN="/Applications/LilyPond.app/Contents/Resources/bin/lilypond"
else
  echo "LilyPond was not found."
  echo "Install LilyPond, or run with:"
  echo "  LILYPOND=/path/to/lilypond $0 your-file.ly"
  exit 1
fi
CONVERT_LY_BIN="$(dirname "$LILYPOND_BIN")/convert-ly"

prepare_export_file() {
  local file="$1"
  local tmp_file

  if ! grep -Fq '\include "oll-core/package.ily"' "$file"; then
    tmp_file="${file}.with-export"
    if grep -Eq '^[[:space:]]*\\version[[:space:]]+"' "$file"; then
      awk '
        BEGIN { inserted = 0 }
        {
          print
          if (!inserted && $0 ~ /^[[:space:]]*\\version[[:space:]]+"/) {
            print "\\include \"oll-core/package.ily\""
            print "\\loadPackage lilypond-export"
            print ""
            print "opts.exporter = #exportMusicXML"
            inserted = 1
          }
        }
      ' "$file" > "$tmp_file"
    else
      {
        printf '%s\n' '\include "oll-core/package.ily"'
        printf '%s\n' '\loadPackage lilypond-export'
        printf '\n'
        printf '%s\n' 'opts.exporter = #exportMusicXML'
        printf '\n'
        cat "$file"
      } > "$tmp_file"
    fi
    mv "$tmp_file" "$file"
  elif ! grep -Fq 'opts.exporter = #exportMusicXML' "$file"; then
    tmp_file="${file}.with-exporter"
    {
      printf '%s\n' 'opts.exporter = #exportMusicXML'
      cat "$file"
    } > "$tmp_file"
    mv "$tmp_file" "$file"
  fi

  if ! grep -Fq '\FileExport #opts' "$file"; then
    tmp_file="${file}.with-layout-export"
    awk '
      BEGIN { last_layout = 0 }
      {
        lines[NR] = $0
        if ($0 ~ /^[[:space:]]*\\layout[[:space:]]*\{/) {
          last_layout = NR
        }
      }
      END {
        for (i = 1; i <= NR; i++) {
          print lines[i]
          if (i == last_layout) {
            print "\t\\FileExport #opts"
          }
        }
        if (!last_layout) {
          print ""
          print "\\layout {"
          print "\t\\FileExport #opts"
          print "}"
        }
      }
    ' "$file" > "$tmp_file"
    mv "$tmp_file" "$file"
  fi
}

for input in "$@"; do
  if [[ ! -f "$input" ]]; then
    echo "File not found: $input"
    exit 1
  fi

  input_dir="$(cd "$(dirname "$input")" && pwd)"
  input_file="$(basename "$input")"
  input_base="${input_file%.ly}"
  temp_dir="$(mktemp -d "${TMPDIR:-/tmp}/lilypond-musicxml.XXXXXX")"
  work_file="$temp_dir/$input_file"

  cleanup() {
    rm -rf "$temp_dir"
  }
  trap cleanup EXIT

  cp "$input" "$work_file"
  if [[ -x "$CONVERT_LY_BIN" ]]; then
    "$CONVERT_LY_BIN" -e "$work_file" >/dev/null
  fi
  prepare_export_file "$work_file"

  (cd "$temp_dir" && "$LILYPOND_BIN" -I "$OLL_PARENT" -o "$input_dir/$input_base" "$work_file")
done
