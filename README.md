# Ringtails

A party game for 1 to 8 players, as raccoons in somebody else's house. Everybody plays at once: run, jump and shove through quick games, back to back, until one of you is dancing on the podium. Bots fill the empty seats.

**[Play it in your browser](https://ringtails.jaybulb.com)**. It's free, and there's nothing to install. On a computer, use a keyboard or gamepads. On a phone, hold it sideways and use your thumbs.

[![Eight raccoons on a rug under the word Ringtails](docs/ringtails.jpg)](https://ringtails.jaybulb.com)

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

## Controls

| Player | Run | Jump | Shove |
|---|---|---|---|
| Keyboard 1 | WASD | Space | F |
| Keyboard 2 | Arrows | . | / |
| Keyboard 3 | IJKL | U | O |
| Gamepad | Stick | A | X |
| Phone | Left thumb | Jump button | Shove button |

Press any of your keys to join, then Enter to start. `-` and `+` change the number of raccoons, `0` turns the sound off, `F11` is full screen and `Esc` pauses.

On a gamepad, Start starts the party and pauses it, Back leaves while paused, and LB and RB change the number of raccoons. If a gamepad drops out during a party, the game pauses. In the lobby, a bot takes its seat until you press a button to join again.

## Play online

Press `H` in the lobby, or tap Play online, and send your friends the link. They can also press `G` and type the four letter code. Everybody plays on their own computer or phone, up to eight of you, and bots fill the rest. The host starts the party. If you turn up late, you're in the next one.

Everybody needs the same version, so the simplest thing is for everybody to use the website. The Mac, Windows, Linux, iPhone and iPad games can only play others of the same kind.

## Downloads and code

Downloads for Mac, Windows and Linux are under [Releases](https://github.com/nulljosh/ringtails/releases/latest). To run it from the code, open the `godot` folder in [Godot 4.7](https://godotengine.org) and press play. Every push builds it for Mac, Windows, Linux and the web. So far people have only played it on macOS 13; the browser version is checked in Chrome, Safari's engine and an imitation phone, not on a real phone yet.

Tests, with no window: `godot --headless --path godot -- --qa rules`, or `--qa party 6` for whole parties of six bots, or `--qa speed` to time every game. All the sound comes from `godot/tools/audio.py`.

The website is in `site/`, with the small server that online parties go through (`site/room.js`, tested with `node site/test-room.mjs` while `wrangler dev` runs). `sh site/deploy.sh` builds it from the latest good run on GitHub and puts it live.

Every push is tested, filmed and built for each platform on GitHub, under Actions. The iPhone, iPad and Mac App Store versions come from the branch `store`, and their text is in `appstore/`.

## The first version

`flat/` holds the original 2D Mac game, with a board, turns, and paint and hide. It needs macOS 13 or later and Xcode: `flat/build.sh`, then open `flat/build/Ringtails.app`.
