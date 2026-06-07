# LilyPond to MusicXML Finder Service

Accion rapida de macOS Finder para convertir archivos LilyPond `.ly` a MusicXML (`.xml`) desde el menu contextual.

Quick Action for macOS Finder to convert LilyPond `.ly` files to MusicXML (`.xml`) from the right-click menu.

## Resumen En Espanol

Este repositorio instala un Servicio/Accion rapida de Finder llamado:

```text
LilyPond - Convertir a MusicXML
```

Uso:

1. Selecciona uno o varios archivos `.ly` en Finder.
2. Haz clic derecho.
3. Elige `Acciones rapidas` o `Servicios`.
4. Ejecuta `LilyPond - Convertir a MusicXML`.

El archivo `.xml` se genera en la misma carpeta que el `.ly`.

El archivo original no se modifica. El servicio trabaja sobre una copia temporal, ejecuta `convert-ly` para actualizar sintaxis antigua de LilyPond, inyecta `lilypond-export` si hace falta y despues compila con LilyPond.

### Instalacion Rapida

```bash
git clone https://github.com/USUARIO/lilypond-musicxml-finder-service.git
cd lilypond-musicxml-finder-service
./install.sh
```

Sustituye `USUARIO` por el usuario de GitHub donde publiques el repositorio.

Requisitos:

- macOS
- Git
- LilyPond 2.26 o compatible

Ruta probada para LilyPond:

```text
/Applications/lilypond-2.26.0/bin/lilypond
```

Si macOS bloquea el ejecutable descargado:

```bash
xattr -dr com.apple.quarantine /Applications/lilypond-2.26.0
```

Si algo falla, revisa:

```text
/tmp/lilypond-musicxml-service.log
```

### Limitaciones

`lilypond-export` es antiguo e incompleto. El MusicXML generado puede requerir revision en Finale, Dorico, MuseScore, Sibelius u otro editor. Aun asi, suele ser una forma practica de recuperar musica desde LilyPond cuando `python-ly` da resultados peores.

It uses:

- [LilyPond](https://lilypond.org/)
- [openlilylib/oll-core](https://github.com/openlilylib/oll-core)
- [openlilylib/lilypond-export](https://github.com/openlilylib/lilypond-export)
- LilyPond's `convert-ly` to modernize older `.ly` syntax on a temporary copy before export

The original `.ly` file is not modified.

## What It Installs

The installer creates:

```text
~/Library/Scripts/LilyPondMusicXML/
~/Library/Scripts/LilyPondMusicXML/convert-lilypond-to-musicxml.sh
~/Library/Scripts/LilyPondMusicXML/work/oll-core
~/Library/Scripts/LilyPondMusicXML/work/lilypond-export
~/Library/Services/LilyPond - Convertir a MusicXML.workflow
```

After installation, select one or more `.ly` files in Finder, right-click, then choose:

```text
Quick Actions / Services > LilyPond - Convertir a MusicXML
```

The generated `.xml` file is written next to the selected `.ly` file.

## Requirements

- macOS
- Git
- LilyPond 2.26 or compatible

This was tested with the standalone macOS LilyPond folder installed at:

```text
/Applications/lilypond-2.26.0/bin/lilypond
```

The helper also checks:

```text
/Applications/LilyPond.app/Contents/Resources/bin/lilypond
```

You can override the path with:

```bash
LILYPOND=/path/to/lilypond convert-lilypond-to-musicxml.sh file.ly
```

## Installation

Clone this repository and run:

```bash
./install.sh
```

If macOS quarantines a downloaded LilyPond folder, remove the quarantine flag:

```bash
xattr -dr com.apple.quarantine /Applications/lilypond-2.26.0
```

## How It Works

For each selected `.ly` file, the service:

1. Copies the file to a temporary folder.
2. Runs `convert-ly -e` on the temporary copy, so older LilyPond syntax can compile with modern LilyPond.
3. Injects the `lilypond-export` setup if the file does not already contain it.
4. Adds `\FileExport #opts` to the last `\layout` block, which normally belongs to the main score rather than embedded incipits.
5. Runs LilyPond with the openlilylib include path.

This is intentionally non-destructive: your source `.ly` file remains unchanged.

## Troubleshooting

If Finder shows an error dialog, inspect:

```text
/tmp/lilypond-musicxml-service.log
```

If the service does not appear in Finder:

1. Open `System Settings`.
2. Go to `Keyboard > Keyboard Shortcuts > Services`.
3. Enable `LilyPond - Convertir a MusicXML`.
4. Relaunch Finder if needed.

```bash
killall Finder
```

If LilyPond cannot run, test it directly:

```bash
/Applications/lilypond-2.26.0/bin/lilypond --version
```

## Known Limitations

`lilypond-export` is old and incomplete. The generated MusicXML can be useful, but complex LilyPond features may export imperfectly. This workflow is best understood as a practical bridge from LilyPond to notation programs that can import MusicXML.

## Spanish Summary

Este repositorio instala una Acción rápida de Finder para convertir archivos `.ly` de LilyPond a MusicXML con botón derecho. El archivo original no se modifica: el servicio trabaja sobre una copia temporal, actualiza sintaxis antigua con `convert-ly`, inyecta `lilypond-export` si hace falta y genera el `.xml` junto al `.ly`.
