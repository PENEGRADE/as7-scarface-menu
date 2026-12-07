# AS7 Scarface Menu

A client-side menu for **your own Roblox experience**: a tabbed menu (Home, Move, Combat, Grab, Style), draggable floating buttons, and a status HUD.

## Files

| File | Where it goes |
|------|---------------|
| `AS7_Scarface_Complete.lua` | LocalScript in `StarterPlayer > StarterPlayerScripts` |
| `AS7AutoGrab_Server.lua` | Script in `ServerScriptService` |

## Setup

1. Create a **LocalScript** in StarterPlayerScripts and paste in `AS7_Scarface_Complete.lua`.
2. For Auto Grab, create a **Script** in ServerScriptService and paste in `AS7AutoGrab_Server.lua`.
3. Create a **Folder** named `Collectibles` in Workspace and put the collectible `BasePart`s inside it.
4. Press Play.

Without steps 2 and 3, everything else works and the Auto Grab toggle shows "Not installed".

## Features

- Tabbed menu with animated open/close and page transitions
- Three themes (Scarface, Miami Gold, Night) that recolor the whole UI
- Scale control that also auto-fits small screens
- Floating buttons (Auto Left, Auto Right, HUD, Menu): tap to use, drag to move
- Status HUD with FPS and walk speed
- Duel countdown timer with end-of-time flash
- Server-checked Auto Grab (range and pickup decided on the server)

## Controls

- `RightShift`: show or hide the menu
- `1` to `5`: switch pages
- Header: drag to move the menu

## Notes

- The Auto Grab server script awards `leaderstats.Brainrots`; edit it to fit your own game.
- This project is meant for experiences you own or have permission to script.
