# Ringtails

You're a raccoon. The house isn't yours. Grab snacks, get them out the window, and don't let the homeowner catch you.

An early Mac party game for 2 to 8 players on one keyboard, one key each. Bots fill the empty seats.

![The house board](media/board.png)
![Jumping bin lids](media/lids.png)

- **Party:** scurry round the house, use items on your friends, and play a minigame every round. There are five.
- **Paint and hide:** pick colours off the wall, paint yourself to match, and hold still while the light comes round.

[Trailer](media/trailer.mp4) and [gameplay](media/gameplay.mp4). Both were recorded before the party mode, so they only show paint and hide.

## Run it

You need a Mac on macOS 13 or later with Xcode installed.

```
./build.sh
open build/Ringtails.app
```

`build.sh` also runs the tests, including a scripted playthrough. `film.swift` and `score.py` make the videos and need ffmpeg.

This version is flat. A 3D one with online play is next, see [the roadmap](roadmap.md).
