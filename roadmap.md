# Ringtails

A Mac party game for 2 to 8 raccoons who broke into a house at night, while the homeowner wanders about with a flashlight. An original game: our own names, art, rooms and rules.

What we learned from the two games that inspired it:
- Meccha Chameleon: painting yourself is the joke and the skill. One idea, cheap, fun to watch.
- Pummel Party: a board ties short minigames together, items let you be mean, bots fill empty seats.

## A match (about 25 minutes)
1. The house is the board. Every room is a stop, and doors open and shut between turns.
2. On your turn, scurry up to six rooms. Rooms give you snacks, an item, or trouble.
3. After everyone moves, all play one minigame. Winners get snacks.
4. Carry enough snacks to the open window and you get one stash out. The open window then moves rooms.
5. First to three stashes, or the most when the sun comes up after ten rounds.

## Items
Leaf blower (blow the leader back four rooms), squeaky toy (send the homeowner to the leader), oven mitt (saves you once), snack magnet (pull four snacks off the richest).

## Minigames
One key each, so eight people fit round one keyboard: Lights on, Fridge raid, Bin lids, Quick coat, Jam jar. Paint and hide is still its own mode on the menu.

## Order of work
The 2D version is a poor party game next to the two that inspired it. Those are 3D, online, and you run around freely. The next version is a rebuild.
- [ ] 0.3 3D rebuild in Godot, **in progress in `godot/`** (started 2026-12-23 on the iMac session; don't start a second one). No board and no turns: eight 30-second games back to back, everyone running, jumping and shoving at once. Local and bots first, then online and paint and hide
- [ ] 0.4 Play it with real people and fix what isn't funny. Controllers. Paint and hide as a party round
- [ ] 0.5 New trailer with the party in it
- [ ] 1.0 Steam

## Steam
1. Sign up as a Steamworks partner: identity, bank and tax forms. Joshua has to do this.
2. Pay US$100 per game. It comes back after US$1,000 in sales.
3. Store page up as "coming soon" for at least two weeks. Months is better, for wishlists.
4. Mac build must be 64-bit and notarized by Apple. Upload with steamcmd.
5. Valve reviews the page and the build. Check the current waiting period in Steamworks before picking a date.
6. Most Steam players are on Windows and this is AppKit. Decide on a Windows port before 0.5, while the code is small.

Docs: https://partner.steamgames.com/steamdirect and https://partner.steamgames.com/doc/store/application/platforms
