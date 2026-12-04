# Claw

*Working title.* A community-driven video game built with [Godot](https://godotengine.org/).

## What makes it different

The players steer the game. While playing, you can report bugs and suggest features or content without leaving the game. If someone has already raised the same idea or bug, you vote for theirs instead.

**The issue with the most votes is the next thing that gets worked on.**

The game will grow out of early playtesting and community feedback rather than a fixed design document. The specification will take shape as we go. The current version is in the [game specification](spec/game_spec.md).

## Status

Early development. You can walk a character around a mostly empty world. Copies of the game running on the same local network find each other automatically: the first one started hosts the game, later ones join it, and each player sees the others' characters (in orange) walk around. The first time you start the game, Windows may ask whether to allow it through the firewall. Allow it on private networks so other players can join. Stopping on the yellow Feedback pad opens a box where you can type feedback. Submitted feedback is saved as a `.txt` file in a `feedback` folder in the game's user data folder, which on Windows is `%APPDATA%\Godot\app_userdata\Claw\feedback`. It isn't sent anywhere yet.

## How feedback works

The plan is:

1. **Submit:** report a bug or suggest an idea from inside the game.
2. **Vote:** back ideas and bugs that other players have already submitted.
3. **Build:** the top-voted item is worked on next, then the cycle repeats.

The details are still being worked out and will be refined with playtesters.

## Built with

- [Godot Engine](https://godotengine.org/) 4.7, using the Compatibility renderer so the game runs on low-end hardware.

## Running the game from source

### Install Godot

Download the standard (not .NET) build of **Godot 4.7** for your platform from [godotengine.org/download](https://godotengine.org/download). Godot doesn't need installing: unzip it and run the executable.

### Install addons

Third-party addons aren't stored in this repository. They're listed in `plug.gd` and installed by [gd-plug](https://github.com/imjp94/gd-plug), which needs [git](https://git-scm.com/downloads) on your `PATH`. From a terminal in the repository folder, run:

```sh
<path-to-godot-executable> --headless --path . -s plug.gd install
```

Run this before opening the project for the first time, and again whenever `plug.gd` changes.

### Launch the game

From a terminal in the repository folder, open the project in the Godot editor:

```sh
<path-to-godot-executable> --path . -e
```

Leave out `-e` to run the game without opening the editor.

### Run the tests

Tests use [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4), which is installed with the other addons. From a terminal in the repository folder, run:

Windows (PowerShell):

```powershell
$env:GODOT_BIN = "<path-to-godot-executable>"
.\addons\gdUnit4\runtest.cmd -a res://test -c
```

Linux:

```sh
GODOT_BIN=<path-to-godot-executable> bash addons/gdUnit4/runtest.sh -a res://test -c
```

A game window opens briefly while the tests run, because the tests simulate mouse clicks and Godot doesn't deliver input in headless mode. `-c` runs every test even after one fails, instead of stopping at the first failure. An HTML report is written to `reports/`.

## Building an executable

Exporting turns the project into a game that runs without Godot installed.

### One-time setup: export template

Godot needs an export template, a prebuilt game runtime, to build the executable. It's installed once per machine for each Godot version, and it isn't stored in this repository.

1. In the editor, open **Editor → Manage Export Templates…**.
2. Select only **Windows x86_64 → `windows_release_x86_64.exe`**.
3. Click **Download and Install**.

### Export

From a terminal in the repository folder, run:

```sh
<path-to-godot-executable> --headless --path . --export-release "Windows Desktop" publish/Claw.exe
```

This builds a single release executable, `publish/Claw.exe`, which you can launch directly. Exported builds are ignored by git.

## Contributing

This is not an open-source project that accepts outside code contributions, and pull requests will not be accepted. The way to shape the game is through the in-game feedback and voting system.

You are free to fork the repository and use the code for any purpose under the licence below.

## Licence

Released under the [MIT Licence](LICENSE). You may use, copy, modify, fork and distribute it for any purpose.
