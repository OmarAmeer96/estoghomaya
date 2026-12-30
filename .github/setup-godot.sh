#!/bin/bash
# Installs Godot 4.8 and the export templates this project needs. Arguments: file names inside the templates archive.
set -e
trap 'echo "::error::setup-godot.sh stopped at line $LINENO: $BASH_COMMAND | $(ls | tr "\n" " ") $(ls godot 2>/dev/null | tr "\n" " ")"' ERR
V=4.8
B=https://github.com/godotengine/godot/releases/download/$V-stable
cd "$RUNNER_TEMP"
# zip, folder, names...: takes files out without their folders (there is no unzip on the Windows machine)
take() { python -c 'import sys,zipfile,os
z=zipfile.ZipFile(sys.argv[1])
for n in sys.argv[3:] or z.namelist():
    p=os.path.join(sys.argv[2],os.path.basename(n)); open(p,"wb").write(z.read(n)); os.chmod(p,0o755)' "$@"; }
[ "$RUNNER_OS" = Windows ] && G=win64.exe.zip || G=linux.x86_64.zip
curl -sSfLO --retry 5 --retry-all-errors $B/Godot_v$V-stable_$G
curl -sSfLO --retry 5 --retry-all-errors $B/Godot_v$V-stable_export_templates.tpz
curl -sSfL $B/SHA512-SUMS.txt | grep -E " +Godot_v4.8-stable_($G|export_templates.tpz)\$" | sha512sum -c
take Godot_v$V-stable_$G .
if [ "$RUNNER_OS" = Windows ]; then
  # the console program starts the other one, found by its name
  mkdir -p godot && mv Godot_v$V-stable_win64*.exe godot/
  printf '#!/bin/bash\nexec "%s" "$@"\n' "$PWD/godot/Godot_v$V-stable_win64_console.exe" > godot/godot
  echo "GODOT_EXE=$(cygpath -w "$PWD/godot/Godot_v$V-stable_win64.exe")" >> "$GITHUB_ENV"
  cygpath -w "$PWD/godot" >> "$GITHUB_PATH"
  PATH=$PWD/godot:$PATH
  T=$(cygpath -m "$APPDATA")/Godot/export_templates/$V.stable
else
  sudo mv Godot_v$V-stable_linux.x86_64 /usr/local/bin/godot
  T=~/.local/share/godot/export_templates/$V.stable
fi
mkdir -p "$T"
take Godot_v$V-stable_export_templates.tpz "$T" templates/version.txt "$@"
rm Godot_v$V-stable_export_templates.tpz
godot --version
