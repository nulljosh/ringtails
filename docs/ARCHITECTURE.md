# Architecture

Ringtails is a 3D party game for one to eight players, made in Godot 4.7. Animals in somebody else's house play quick minigames back to back, and bots fill the empty seats. The game is written in GDScript, with a small Cloudflare Worker for the website and online play.

## How it runs

- Browser: the web export is served from ringtails.jaybulb.com.
- Mac, Windows, Linux: desktop exports built by GitHub Actions.
- iPhone, iPad, Mac App Store: built from the `store` branch.

Keyboard, gamepad and touch all work. `main.gd` runs the loop: lobby, title card, countdown, game, scores, podium.

## Online play

The room is never sent. The host sends everyone the same random seed and the same button presses, sixty times a second, and every device plays the same party from them. This only works if the sums come out identical on every chip, so anything that decides a game uses `godot/src/same.gd` instead of the built-in math. `tools/same.py` fails when other math slips in, or when game behaviour changes without raising the play version.

Messages go through a relay. Each party is a Durable Object that passes messages on without reading or storing them. A second one keeps the list of open parties.

## Files

| File | What it does |
|---|---|
| `godot/src/main.gd` | The party: joining, input, rounds and scores |
| `godot/src/games/game.gd` | What every minigame shares: floor, clock, winner |
| `godot/src/games/*.gd` | One file for each minigame, plus the lobby and podium |
| `godot/src/critter.gd` | How an animal moves and wobbles |
| `godot/src/homeowner.gd` | The sleepy person with the flashlight |
| `godot/src/hud.gd` | Names, scores and title cards |
| `godot/src/kit.gd`, `fx.gd` | Shared shapes and materials, confetti and jam stains |
| `godot/src/online.gd`, `same.gd` | Online play and the sums that match everywhere |
| `godot/src/sound.gd` | Plays effects and music |
| `godot/src/qa.gd` | Tests with no window |
| `godot/src/film.gd`, `trailer.gd`, `store.gd` | The game playing itself for test video, trailer and store pictures |
| `godot/tools/audio.py`, `music.py` | Make the sound effects and write the soundtrack |
| `site/worker.js`, `room.js` | Website, video byte ranges and party rooms |
| `site/build.sh`, `deploy.sh` | Build the site from a CI run and publish it |
| `appstore/` | Export scripts, Mac sandbox settings and store text |
| `flat/` | The first version, a 2D Mac game in Swift |

## Where data lives

The game keeps one local log, a line for each game played with humans in it, to help with tuning. It stays on the device. The server keeps only the codes of parties that are open to join.

## Build and test

Open the `godot` folder in Godot to run it. `--qa rules`, `--qa party 6` and `--qa speed` test it headless.

`.github/workflows/party.yml` runs the rules and whole bot parties for each player count, films every minigame and a trailer, and builds the Mac, Windows, Linux and web versions. `store.yml` builds the unsigned App Store apps, runs them in simulators and a Mac sandbox, and renders the store pictures. `audio.yml` records the soundtrack with a sampled band.

## Deploy

`site/deploy.sh` takes the trailer and web build from a passing Party run, builds `site/public` and deploys it with Wrangler.
