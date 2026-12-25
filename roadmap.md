# Ringtails

A party game for 2 to 8 raccoons who broke into a house at night. An original game: our own names, art, rooms and rules.

What we learned from the two games that inspired it:
- Meccha Chameleon: painting yourself is the joke and the skill. One idea, cheap, fun to watch.
- Pummel Party: short minigames back to back, being mean is the fun, bots fill empty seats.

The first version (in `flat/`) had a board and turns. Too much waiting, so both are gone.

## Order of work
- [x] 0.3 3D rebuild in Godot, in `godot/`, and in the browser at ringtails.jaybulb.com. No board and no turns: eight 30-second games back to back, everyone running, jumping and shoving at once. Local, bots, and online with a room code (`godot/src/online.gd`, and the relay in `site/room.js`)
- [ ] 0.4 Play it with real people and fix what isn't funny. Paint and hide is in as a party round, and gamepads can start, pause and leave. None of it, online included, has been tried by real people yet
- [x] 0.5 New trailer with the party in it. Script is `godot/src/trailer.gd`, filmed on GitHub with every push
- [ ] 1.0 App Store for iPhone, iPad and Mac, then Steam

## Steam
1. Sign up as a Steamworks partner: identity, bank and tax forms. Joshua has to do this.
2. Pay US$100 per game. It comes back after US$1,000 in sales.
3. Store page up as "coming soon" for at least two weeks. Months is better, for wishlists.
4. Mac build must be 64-bit and notarized by Apple. Upload with steamcmd.
5. Valve reviews the page and the build. Check the current waiting period in Steamworks before picking a date.
6. Most Steam players are on Windows. The Godot version builds for Windows, Mac and Linux already.

Docs: https://partner.steamgames.com/steamdirect and https://partner.steamgames.com/doc/store/application/platforms
