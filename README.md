# The Last Shift | playable prototype 0.1

A short first-person survival game for desktop keyboards. All geometry and audio are generated in Ward.gd. No asset packs or plugins needed. Open project.godot in Godot 4.8 and press F5 for local play. Start with low sound. Contains jumpscares, sudden sounds and flickering lights. Disable ambient flicker with L on the title screen. Scare movement remains.

## GitHub build
Create an empty repository on GitHub. In PowerShell, open the extracted folder containing project.godot. With Git installed, replace YOURNAME and REPO below and run

    git init
    git add .
    git commit -m "The Last Shift prototype"
    git branch -M main
    git remote add origin https://github.com/YOURNAME/REPO.git
    git push -u origin main

Alternatively use GitHub Desktop to create a repository, copy these contents including .github into its root, commit and publish. For browser uploads, create .github/workflows/build.yml through Add file > Create new file and paste its contents if the uploader skips hidden folders.

Open Actions > Build The Last Shift > latest run. The workflow uses Godot 4.5.1 with matching release templates. Download the Windows artifact, extract it and keep the EXE and PCK together. The unsigned executable may prompt Windows SmartScreen. Test before release. The Web artifact is separate.

## itch.io
Upload the Windows artifact ZIP as a downloadable Windows game. Alternatively choose HTML, upload the Web artifact ZIP with index.html at its root and enable browser play and fullscreen. Test on a draft page before publishing. Include a warning about jumpscares, flashing lights and sudden sounds. Credit Godot Engine https://godotengine.org/license/ and review https://docs.godotengine.org/en/stable/about/complying_with_licenses.html for third-party notices before distribution.

## Shift notes
Use WASD, mouse or left/right arrows, Shift to sprint, F to toggle the rechargeable lamp, P to pause. C cycles three cameras and returns to your body. Time keeps passing on camera. Restore the corner relays with E in any order. Coordinates increase east and south. A is (1,1), B (13,1), C (1,8). Your pursuer wakes at the first relay and speeds up each time. Return to (7,8) and type the displayed code with the top number row. Enter after death returns to title.

Headless smoke test from this directory with Godot on PATH

    godot --headless -s smoke.gd

The test places the player at the relays. It checks camera cycling, pathfinding, interactions, escape and capture. It does not evaluate rendering, sound quality or difficulty.
