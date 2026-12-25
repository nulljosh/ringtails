# Ringtails

A party game for 1 to 8 players: a raccoon, a penguin, a duck, a bear, a cat, a fox, a frog and a rabbit in somebody else's house. Everybody plays at once: run, jump and shove through quick games, back to back, until one of you is dancing on the podium. Bots fill the empty seats.

It's free, and it plays in the browser with nothing to install. On a computer, use a keyboard or gamepads. On a phone, hold it sideways and use your thumbs.

![Eight animals on a rug under the word Ringtails](docs/ringtails.jpg)

## The games

- **Table Rumble:** shove everybody off a shrinking table
- **Crumbly Floor:** tiles crack, then drop
- **Snack Grab:** run snacks to the window, or knock them out of somebody's paws
- **Lights On:** tiptoe to the fridge, and freeze when the homeowner looks
- **Hot Alarm:** pass the clock before it goes off
- **Mop Spin:** jump the mops
- **Paint the Floor:** cover the most floor in your colour
- **Golden Doughnut:** hang on to it for ten seconds
- **Paint and Hide:** run through a puddle, then stand on a rug of the same colour before the homeowner looks

Everybody is covered in jam. Every shove leaves a splat, and sticky feet leave prints. Soda cans drop in too: shove one and it fizzes, spins off and blows up on whoever it finds.

Knocked out? You're not done. Run to aim, shove to throw a pie at whoever is left.

Some rounds come with a twist, like moon gravity or very big heads. The last round pays double.

Between games you all run down a hallway with three doors, and the door with the most animals at it is the next game. With an even number of you, one round is played in two crews. At the end of the night there are two extra prizes, for things like the most shoves or the best shot with a pie, and they can change who wins.

New here? [Watch a raccoon explain it](https://ringtails.jaybulb.com/#how). It has won once.

## Controls

| Player | Run | Jump | Shove |
|---|---|---|---|
| Keyboard 1 | WASD | Space | F |
| Keyboard 2 | Arrows | . | / |
| Keyboard 3 | IJKL | U | O |
| Gamepad | Stick | A | X |
| Phone | Left thumb | Jump button | Shove button |

Press any of your keys to join, then Enter to start. `-` and `+` change the number of players, `0` turns the sound off, `F11` is full screen and `Esc` pauses.

On a gamepad, Start starts the party and pauses it, Back leaves while paused, and LB and RB change the number of players. If a gamepad drops out during a party, the game pauses. In the lobby, a bot takes its seat until you press a button to join again.

## Play online

Press `P` in the lobby, or tap Play online, to join whoever is on. To play with friends, press `H` and send them the link, or they can press `G` and type your four letter code. Everybody plays on their own computer or phone, up to eight of you, and bots fill the rest. If you turn up late, you're in from the next game.

Every kind of device plays with every other: iPhone, iPad, Android, Mac, Windows, Linux and the browser. They need the same version of the games. If yours is too old, it says so.

## Downloads and code

Downloads for Mac, Windows and Linux are under [Releases](https://github.com/nulljosh/ringtails/releases/latest). To run it from the code, open the `godot` folder in [Godot 4.7](https://godotengine.org) and press play. Every push builds it for Mac, Windows, Linux and the web, and `.github/workflows/android.yml` builds it for Android. So far people have only played it on macOS 13; the browser version is checked in Chrome, Safari's engine and an imitation phone, not on a real phone yet.

Tests, with no window: `godot --headless --path godot -- --qa rules`, or `--qa party 6` for whole parties of six bots, or `--qa speed` to time every game. The sound effects come from `godot/tools/audio.py` and the music from `godot/tools/music.py`, which writes the notes and has a sampled band play them on GitHub. Anything that decides a game must use the sums in `godot/src/same.gd`, and `python3 tools/same.py` checks that.

The website is in `site/`, with the small server that online parties go through (`site/room.js`, tested with `node site/test-room.mjs` while `wrangler dev` runs). `sh site/deploy.sh` builds it from the latest good run on GitHub and puts it live.

Every push is tested, filmed and built for each platform on GitHub, under Actions. The iPhone, iPad and Mac App Store versions come from the branch `store`, and their text is in `appstore/`.

## The first version

`flat/` holds the original 2D Mac game, with a board, turns, and paint and hide. It needs macOS 13 or later and Xcode: `flat/build.sh`, then open `flat/build/Ringtails.app`.
