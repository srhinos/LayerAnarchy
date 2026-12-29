# Layer Anarchy

## 0.2.9

- Fixed: a password box could pop up at every login when a channel Layer Anarchy uses had been given a password. Layer Anarchy now closes it whenever the game asks and leaves that channel alone for a day. With Gamepad UI on, where only you can close it, it shows once a day at most.
- Layer Anarchy now holds at most 5 chat channels, counting the ones the game refused, which stay in your list until you log out.
- The swap limit notice now says the limit is the game's, **Game cap in Felwood · reset in ~15m**, and wraps onto a second line instead of being cut off in zones with long names.
- VoidLayer 0.6.24 added a player whose random channel picks are followed at once; Layer Anarchy follows them too.
- EZSwitchLayers, Forever Layer Atlas and LayerDrift count as other layer addons, since they invite, accept or leave groups by themselves.

## 0.2.8

- Fixed: a channel join in combat or in chat lockdown, such as AutoLayer's switch to the next day's channel, was blocked by the game ("tried to call the protected function"). Joins now wait until the game allows them.
- VoidNet now runs as two halves, each with its own channel, and your name decides which half you're in. Layer Anarchy joins your half's channel, as VoidLayer does.
- From December 31, VoidNet moves each hour to a random channel that a known Void player picks and passes on by hidden whisper. Layer Anarchy follows it as VoidLayer does; until it hears the pick, it waits in the usual channel and asks for it.
- Fixed: when VoidNet's channel turned you away (most likely because it was full), Layer Anarchy moved to a backup channel, and every refused channel stayed in your list until you logged out. It now tries the same channel again after 20, 40 and 80 seconds, then every 5 minutes, as VoidLayer does.
- Forever Layer Swap Combined, Layer Swapper: No Restrictions, Layer Anarchy Groups, Swap Forever, UnlimitedLayerHop, Layer Panic, Waymaker - Layers, ReLayer Relayer: Layer swap and Beckon count as other layer addons, since they invite, accept or leave groups by themselves.

## 0.2.7

- New option **Safe mode**, on by default: while you're dead, swaps leave LayerSwap's language (LayerSwap, Bulo and Forever Simple Layer hosts) until you're alive and use the other networks. LayerSwap hosts kick anyone who joins them dead and won't host them again for a day.
- Fixed: most of the channels the game refused were refused because Layer Anarchy joined a new channel before the game had let go of the old one. It now waits for the old one to go, and tries a refused channel once more before counting it as refused.
- Players of Bulo Layer Forever and Forever Simple Layer who also run LayerSwap ask under Bulo's own channel; Layer Anarchy now hosts them too.

## 0.2.6

- Fixed: Layer Anarchy filled up your chat channels until the game said "You can only be in 20 channels at a time". A channel the game refuses stays in your list until you log out, and VoidNet's main channel was refused every hour. Layer Anarchy now joins one AutoLayer channel instead of four, VoidNet stays on the backup channel that worked the hour before, and nothing is joined once you're two channels from the game's limit.
- Fixed: with Gamepad UI on, swapping broke the controller ("tried to call the protected function SetPreferredGamepadInteractTarget()"). Layer Anarchy no longer closes the game's popups then, so you accept the host's invite yourself.
- Asks now carry your Preferred Play language and region (Options › Social), as LayerSwap and Bulo do, and hosts with the same setting are asked first. Players whose setting differed from their host's were moved back once they left the group.
- VoidMap and VoidHonor count as other layer addons, since they now carry VoidLayer's hosting.
- `/la diag` shows how many of the game's 20 channels are in use.
- Fixed: "Left Channel" lines showed when Layer Anarchy left one of its own channels. Its channel messages all stay hidden now, and after a `/reload` a channel the game had refused is no longer taken for a joined one.
- Fixed: when the game took a few seconds to move you, the swap had already left the host's group, and the game put you back on your old layer. While the host is still on another layer, the swap now stays in the group for up to 15 seconds, as LayerSwap does.
- Swaps you were moved back from no longer count in the stats.
- `/la diag` now logs why each join ended, how long each move took, and the game's refresh countdown when the swap leaves a group.
- The minimized box is now a slim one-line bar: the layers icon, your layer, what's happening, and a **Swap** button, so you can ask for a swap without opening the box first. Clicking the bar still opens it, and it still warns and asks for a second press when the zone is capped.
- New option **Opacity**: how solid the box looks while your mouse is away from it. It goes fully solid whenever you're on it, the minimized bar, the layers list or a panel. 100% by default, so nothing changes until you move the slider.

## 0.2.5

- **Accept and leave automatically** is now two options: **Accept invites automatically** and **Leave the host's group automatically**. Untick the second to stay in the host's group after a swap and leave it yourself. If you had the old option off, both start off.
- Fixed: when the game moved you a few seconds after the swap had left a host's group, the swap kept going and moved you again, sometimes several times, using up your swaps. That late move now ends the swap.
- Fixed: when the game dropped VoidNet's channel, VoidNet went quiet until the next hour. It now rejoins after your next fight or zone change.
- Fixed: when the game refused a channel (it answers "not permitted" and greys the channel out until you log out), Layer Anarchy treated it as joined and heard nothing on it. VoidNet now moves to its backup channel, as VoidLayer does; AutoLayer's refused channels show as refused in `/la diag` and are tried again at your next login.
- A host whose move didn't hold (you were moved back) isn't taken again for 10 minutes.
- The swap limit is counted per zone, as LayerSwap measured it: the game moves you 10 times in a zone, then refuses by moving the host onto your layer instead. Once a zone is used up the box says **Capped in Felwood · reset in ~15m**, and swapping there takes a second press, since it would only pull the host over to you; another zone still has its own swaps. A host who was already on your layer no longer reads as a refusal, and the old "Refused – n this hour" guesses are gone.
- Fixed: right after a swap, a mob still on your screen from the layer you'd left could make the addon think you were back on it ("Layer E was B").
- Layers are now told apart by the mobs you see. What a host's addon reports still counts toward which hosts are on which layer, but it no longer merges two layers or names the one you land on; after a targeted swap the label shows "?" until a mob confirms it.
- While hosting, the status line says what's happening: Hosting (inviting Bram), (Bram joined), (moved Bram), or (Bram didn't join / didn't move / is on your layer). When a guest has used up their swaps in the zone, the game moves you to them instead: Hosting (Bram pulled you).
- Fixed: inviting someone yourself, accepting an invite or leaving a group soon after hosting hid that group's chat lines (joins, loot rules). Only the lines of Layer Anarchy's own invites and groups are hidden now.
- Every option explains itself when you hover it.
- **Diagnostics** at the bottom of the options (or `/la diag`) opens a window with a full report, already selected: press Ctrl+C and paste it into a bug report. It covers your changed settings, the networks, the swap limit in each zone with its refusals and when zones reopened, your swaps, recent "moved back" swaps with their timing, the layers in your zone with the codes their mobs carry and their hosts, errors and the last 100 log lines. The log starts fresh with each new version, so old errors don't show up.

## 0.2.4

- New option **Host while queued**: tick it to keep hosting while you're queued or listed in the group finder. Off by default, so hosting still pauses then.

## 0.2.3

- When you can't host right now, LayerSwap and Bulo players see you as busy or Host off, instead of "not updated".
- Hosting pauses while you're listed in the group finder, queued in the dungeon finder or queued for a battleground, so a guest joining your group can't cost you your place.

## 0.2.2

- Your chat channels keep their numbers (General 1, Trade 2 and so on), even when Layer Anarchy joins its channels first or while you're in a dungeon.
- When another layer addon is loaded, the window has a button that disables it and reloads.
- Optional minimap button, off by default: turn it on under the cog's options. Click shows or hides the window; drag it around the minimap's edge. It's a standard LibDBIcon button, so button collectors like HidingBar pick it up.

## 0.2.1

- The nameplate flash while the layer shows "?" is now a single blink half a second after you phase, instead of a second-long flash repeated every 10 seconds.

## 0.2.0

**Layers you can recognise and go back to**
- Layer letters now mean something. Layer Anarchy recognises a layer from the creatures around you, so coming back to one shows its old letter and how long you were away ("Layer B · back after 4m"). A "?" means it hasn't confirmed which layer yet; while it shows, nameplates flash on for a moment now and then to read the creatures around you.
- Click the layer name for a list of the layers in your zone, when you were last on each, and the hosts known to be there. Pick one to swap straight back to it.

**Swapping**
- Every network is asked at once, then more players every few seconds until everyone reachable has been asked. The status shows how many.
- "Ask AutoLayer" appears after about 12 seconds; "Search more" appears only when another /who needs your click.
- Swapping in combat no longer opens the Group Finder.
- Hosts on your own layer no longer count as found.
- The box resets as soon as you leave the host's group.
- Invites from friends and guildmates are left alone during a swap.

**Hosting**
- Friends who whisper "inv" or say "layer" in guild chat are no longer invited by mistake.
- Hosting no longer fills chat with group messages about strangers.
- Fixes for /reload while hosting, and for failed invites holding up your own swap.

**Also**
- Controller support: bind "Controller focus" to put the controller on the box.
- No longer switches off for LayerNumber or PartyLens.
- Many smaller fixes.

## 0.1.1

- Now on Wago.

## 0.1.0

First release.

- One-click layer swap through LayerSwap, AutoLayer, VoidNet and Forever Layer Hop at once.
- Hosts for all four networks.
- Swap in combat, while dead, whenever the game allows.
- Learns the real hourly swap limit from your own swaps and shows a reset countdown after a refusal.
- Network panel: who's on each network, your swaps and hosting, for the last hour or the session.
- Turns itself off if another layer addon is loaded.
