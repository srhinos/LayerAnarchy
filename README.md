# Layer Anarchy

![Layer Anarchy](.github/hero.png)

Every layer addon on Forever runs its own network, so you only reach the hosts who use the same addon you do. The most popular one also decides when you're allowed to swap: not in combat, not while dead, not right after a fight, and only as many times an hour as the addon thinks you should.

I wanted one that talks to all of them and stays out of my way, so I made **Layer Anarchy**.

**Turn off your other layer addon first.** Layer Anarchy stays off while LayerSwap, Bulo Layer Forever, AutoLayer or another layer addon that sends or accepts invites is loaded, so the two don't fight over invites. Its window tells you which one and has a button that disables it for you.

## How it works

- **Swap** asks for an invite on LayerSwap's network (Bulo Layer Forever and Forever Simple Layer use it too), VoidNet and Forever Layer Hop at the same time, then keeps asking more players every few seconds until it finds a host or runs out of people. It takes the first invite that can move you, checks that your layer actually changed, and leaves the group.
- **AutoLayer** hosts only listen to public chat, and Forever doesn't let addons post there. After about 12 seconds an **Ask AutoLayer** button puts the request in your chat box; you press Enter to send it.
- **Hosting** is on by default for all of those networks, flight paths included. Both can be turned off.

## Going back to a layer

- Layer Anarchy recognises layers from the creatures around you, so a layer you come back to keeps its letter: *Layer B · back after 4m*. A "?" means it hasn't confirmed which layer yet. Right after you phase, nameplates blink on for a moment to read the creatures around you.
- Click the layer name for a list of the layers in your zone, when you were last on each, and the hosts known to be there. Pick one to swap straight back to it.

## Swap limits

- Nothing is blocked. Swap in combat, while dead or right after a fight.
- The game moves you about 10 times in a zone, then refuses and moves the host over to you instead. Layer Anarchy counts your swaps in each zone. Once a zone is used up the window says *Game cap in Felwood · reset in ~15m*, and Swap asks for a second press, since another swap there would only pull a host off their layer. Another zone has its own swaps.
- If you want to cap how many invites you send per hour as a host, there's a slider for it, off by default.

## The window

- One status line for what's happening right now: *Hosting (moved Bram)*, *Asking 23/59 – 1 found*, *Refused – host pulled to you*. The border colour follows it.
- **Bars:** how many players each network has, and how your swaps and hosting have gone, for the last hour or the session.
- **Cog:** options.
- **Minimize:** a slim bar with your layer, what's happening and a **Swap** button. Click the bar to open the window again.
- **Minimap button:** optional, off by default. Turn it on in the options.
- **Opacity:** an option for how solid the window looks while your mouse is away from it. It goes fully solid whenever you're on it or a panel is open.
- **Controller:** bind *Controller focus* to put the controller on the box.

## Commands

- `/la` shows or hides the window
- `/la swap` swaps
- `/la focus` puts the controller on the window
- `/la diag` (or **Diagnostics** in the options) opens a report to copy into bug reports

To swap with a key, bind **Swap layer** in the game's Keybindings, under Layer Anarchy.

## Source

GPL-3.0, written from scratch. The bundled libraries (LibStub, CallbackHandler, LibDataBroker, LibDBIcon) keep their own licences. Bugs and ideas go to [GitHub](https://github.com/srhinos/LayerAnarchy).
