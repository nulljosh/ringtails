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

## Play online

In the Mac, Windows and Linux versions, one person per computer. In the lobby, press `H` to host and read your friends the address on the screen. They press `G`, type it in and press Enter. The host starts the party, and anyone can leave with `Esc`, then Backspace.

This works for computers on the same network. To play over the internet, the host's router has to pass UDP port 24680 to their computer, and friends type the host's public address. Everybody needs the same version of the game. It's new and hasn't been played between real computers yet. Browsers and phones can't join.

## Run it from the code

It's early, and there are no downloads yet. Open the `godot` folder in [Godot 4.7](https://godotengine.org) and press play. Every push builds it for Mac, Windows, Linux and the web. So far people have only played it on macOS 13; the browser version is checked in Chrome, Safari's engine and an imitation phone, not on a real phone yet.

Tests, with no window: `godot --headless --path godot -- --qa rules`, or `--qa party 6` for whole parties of six bots, or `--qa speed` to time every game. All the sound comes from `godot/tools/audio.py`.

The website is in `site/`. `sh site/deploy.sh` builds it from the latest good run on GitHub and puts it live.

Every push is tested, filmed and built for each platform on GitHub, under Actions.

## The first version

`flat/` holds the original 2D Mac game, with a board, turns, and paint and hide. It needs macOS 13 or later and Xcode: `flat/build.sh`, then open `flat/build/Ringtails.app`.
