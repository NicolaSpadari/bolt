# Measures and pictures

```sh
blood build bolt.bench.main -o dist/bench && ./dist/bench FILE      # one key press, without a window
BOLT_PROBE=shot.png ./dist/bolt FOLDER FILE                         # key to frame, with a window and a picture
BOLT_PROBE=shot.png BOLT_PROBE_AT=text ./dist/bolt FOLDER FILE      # completions after `text`
BOLT_PROBE=shot.png BOLT_PROBE_ASK=x,y ./dist/bolt FOLDER FILE      # the question on quitting, and a click at x,y
BOLT_PROBE=shot.png BOLT_PROBE_CLICK="x,y x,y,dy" ./dist/bolt FOLDER FILE  # clicks, scrolls, types, keys: see probe.blood
```

With `--headless-daemon` as the last argument there is no window, only the picture.
