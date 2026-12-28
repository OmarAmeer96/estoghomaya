#!/bin/bash
# Which Wine can run the released Windows program without a picture? tests/wine_try.sh IMAGE   (needs Docker, writes out/)
mkdir -p out win; curl -sfL -o w.zip https://github.com/OmarAmeer96/estoghomaya/releases/download/test/estoghomaya-windows.zip; unzip -q -o w.zip -d win; rm w.zip
docker run --rm --network host -v "$PWD:/w" "$1" bash -c 'export DEBIAN_FRONTEND=noninteractive; apt-get update -qq; apt-get install -y -qq --no-install-recommends wine wine64 xvfb xauth > /dev/null 2>&1; wine --version; cd /w
  export WINEDEBUG=-all; timeout 90 wineboot -i > /dev/null 2>&1; echo booted; timeout 100 xvfb-run -a wine win/Estoghomaya/Estoghomaya.exe --headless --log-file "Z:\\w\\out\\app.log" -- --set=pc --no_save --no_measure --window --bot=tell --tell --language=en 2>&1 | tail -20; chmod -R a+rw out' > out/wine.txt 2>&1
cat out/wine.txt out/app.log | tail -30; rm -rf win
