# :bomb: Bomberman Online
**Team:** `President BomBerMan`

---

## :book: Project Overview

**Bomberman Online** is a multiplayer game implemented using **Dart** and **Haskell**, featuring separate client and server components that communicate via **WebSockets** with **JSON-encoded messages**. 

The system follows a **Thick Server, Thin Client** architecture:
* **Server:** Handles all authoritative game logic and state management.
* **Client:** Responsible only for user input handling and rendering the provided state.

Controls involve arrow keys for movement and spacebar for planting bombs.

---

## :rocket: How to Run

### :hammer_and_wrench: Dart Setup
From the root of the project, navigate to the Dart directory:

```bash
cd dart_project
```

To run the server:
```bash
dart run .\lib\server\server_main.dart <players(2-4)> <time(30-600)> --host <port>
```

To run the client:

**Method 1: Run via Dart (Debug Mode)**
```bash
dart run .\lib\client\client_launcher.dart <ip> <port>
```

> **Disclaimer:** If multiple clients are to be run on a single device using this method, launch them sequentially. Running multiple clients simultaneously in debug mode may cause race conditions during app building, leading to errors in asset loading.

**Method 2: Build and Run Executable (Recommended)**

First, build the application
```bash
flutter build windows -t lib/client/client_main.dart
```
Then run the built executable app
```bash
build\windows\x64\runner\Release\bomberman.exe <ip> <port>
```

> **Extra Note:** Building the Windows client (for both methods) requires Windows Developer Mode (symlink support).

### :hammer_and_wrench: Haskell Setup
From the root of the project, navigate to the Haskell directory:

```bash
cd haskell_project
```

To run the server:
```bash
cabal run . -- <players 2-4> <time 30-600> --host <port>
```

To run the client:
```bash
PORT=<client port> cabal run . -- <ip> <server port>
```

---

## Project Status

All components are completed up to **Phase 4**:

| Component        | Phase |
|------------------|-------|
| Dart Server      |   4   |
| Dart Client      |   4   |
| Haskell Server   |   4   |
| Haskell Client   |   4   |

---

## Team Members

| Name                   | Option  | Live Demo Link |
|------------------------|---------|--------------------|
| Dean Robin Alcancia    |   1     | [Demo 1](https://drive.google.com/file/d/1k7F1X6xWojC1dG2PqVUnMmZ4w1kcUAa5/view?usp=sharing)|
| Hedelito Dollison      |   2     | [Demo 2](https://drive.google.com/file/d/1j1S3YO5E44aaE3G-vcEfH57B_rdsMi4u/view?usp=sharing)                     |
| Levie Dianito          |   5     | [Demo 5](https://drive.google.com/file/d/1HMR9oTGK37y_cb7SSifhw-ZjmNCc5Mdx/view?usp=sharing)|
| Ivan Ahron Junio       |   3     | [Demo 3](https://drive.google.com/file/d/1H65OyEASA2dKzOhN9ad0hyBzsVJ48lLZ/view?usp=drive_link)|

