#!/bin/bash
# Both kinds of practice, in both languages, with mouse and with thumbs: they start, are played for a while, and nothing goes wrong.
# MAP=flat: on that map.
cd "$(dirname "$0")/.."; BAD=0; L=$(mktemp -d)
for lang in ar en; do for role in hider hunter; do for t in "" --touch; do
  timeout 60 ${GODOT:-godot} --headless --path . -- --set=phone --no_save --no_measure --window --free_mouse --map=${MAP:-shop} --language=$lang $t --practice=$role --bot=play --for=14 > $L/$lang$role$t.log 2>&1 &
done; done; done; wait
for f in $L/*.log; do if grep -q "BOT .* role" $f && grep -q "BOT .* bye" $f && ! grep -q "SCRIPT ERROR\|handle_crash" $f; then echo "  ok      $(basename $f .log): $(grep -oE 'role [a-z]+' $f | head -1), $(grep -c '"what":"found"' $f) found"; else echo "  FAILED  $(basename $f .log)"; grep -A3 "SCRIPT ERROR" $f | head -8; BAD=1; fi; done
[ $BAD = 0 ] && echo "RESULT practice: OK" || echo "RESULT practice: FAILED"; exit $BAD
