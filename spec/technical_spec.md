# Technical specification

This document describes how the game is built, tested, hosted and delivered: the parts players don't see directly and are unlikely to ask for. That covers things like servers, hosting, deployment, updates, networking, background processing, performance and testing.

What the game is and does from the player's point of view is described in the [game specification](game_spec.md).

## About this document

- **Mostly from the developers.** Anyone, players included, may propose a technical requirement. In practice most will come from the developers, because few players think about how the game is built or hosted.
- **Serving the game specification.** A technical requirement must never contradict the game specification. Where the two meet, the game specification decides what the game does and this one decides how.

### Requirement status

Each requirement has an ID (for example `T-001`) and appears in one of two sections:

- **Implemented:** the requirement is met.
- **Accepted, not yet implemented:** the requirement has been agreed but isn't met yet.

When a requirement is implemented, it moves from the second section to the first, keeping its ID. IDs are never reused.

## Implemented

### Platforms

- **T-001:** Released builds of the game are for Windows (x86_64).
- **T-002:** The game can be developed and tested on both Windows and Linux.

### Testing

- **T-003:** The game's behaviour is covered by automated gdUnit4 tests.
- **T-004:** Every change reaches the main branch through a pull request, and only after the full test suite has passed on it.

### Networking

- **T-005:** Copies of the game on the same local network find each other automatically, with no setup by the players.
- **T-014:** Each copy of the game tries the online server first. If it can't be reached within a few seconds, the game looks for a game on the local network instead, and if there's none, it hosts one. Playing together on a local network, or with a dedicated server run on it, doesn't need the internet.

### Hosting

- **T-006:** The game can run as a dedicated server: a copy of the game with no player of its own, which hosts the game for other players and keeps the world running while they come and go.

## Accepted, not yet implemented

### Hosting

- **T-007:** The online server is hosted on Microsoft Azure.
- **T-008:** The server runs in the Azure region that gives every play tester a good connection. That is the region with the lowest sum of the squares of the testers' pings, so a high ping for one tester counts for more than a low ping for another. For the first play testers, in the UK, South Africa and Mexico, that is France Central.
- **T-009:** Hosting uses the cheapest resources that can run a game for up to 8 players. If the server is a virtual machine, it is a spot instance.
- **T-010:** One command brings the server up: it creates the cloud resources if they don't exist yet, starts the server if it's stopped, and deploys the game to it. Another command takes the server down: by default it deletes the cloud resources, and optionally it only stops and deallocates the server instead. Both can be repeated any number of times.
- **T-011:** The hosting scripts can be run on a developer's machine, and can later be run unchanged from a GitHub Actions pipeline.
- **T-012:** No credentials for the cloud account are stored in the repository. When run by a developer, the scripts sign in through the browser, and once signed in, later scripts don't ask again.
- **T-013:** Deploying uploads as little as possible from the developer's machine: only the game itself, compressed, and only when it has changed. The server downloads everything else it needs itself.
