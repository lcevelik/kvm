# Input Leap — Project Tracker

## Overview

Input Leap is a cross-platform KVM (keyboard-video-mouse) software switch that lets you share a single keyboard and mouse across multiple computers by moving your cursor to the edge of the screen. It is a community-driven fork of Synergy 1.x / Barrier, licensed under GPLv2. Current version: **3.0.3**.

**Supported platforms:** Windows 10+, macOS 10.12+, Linux (X11 & experimental Wayland/libei), FreeBSD, OpenBSD

**Architecture:** C++17 (Qt6 GUI), CMake build system, OpenSSL-encrypted TCP protocol, mDNS/Bonjour auto-discovery, X11/Carbon/Win32 platform abstraction layer.

---

## Goals

- [ ] Achieve full feature parity with Synergy 1.x across Windows, macOS, Linux, and FreeBSD by 2026-09-01
- [ ] Complete Wayland clipboard support for Linux by 2026-07-15
- [ ] Maintain hassle-free reliability with zero-configuration setup across all platforms by 2026-12-01
- [ ] Full libei + libportal integration for modern Wayland compositors (input capture + remote desktop)
- [ ] UTF-8 / international keyboard support across all platform pairs

## In Progress

- [ ] Stabilize cross-platform input handling (keyboard/mouse) for edge-case configurations
- [ ] Improve Bonjour/auto-discovery for seamless server-client connection
- [ ] Wayland support via libei (experimental, behind INPUTLEAP_BUILD_LIBEI cmake flag)
- [ ] File drag-and-drop transfer between screens (partial — server-side send/receive implemented, Linux DnD not working)

## To Do

- [ ] Implement clipboard sharing for Linux/Wayland environments
- [ ] Add FreeBSD CI test coverage (runtime support exists, CI untested)
- [ ] Improve Scroll Lock behavior documentation and user notification
- [ ] Build Flatpak and Snap packages for easier Linux distribution
- [ ] Add GitHub Actions CI/CD pipeline for automated builds across all platforms (currently only builds.yml exists)
- [ ] Implement drag-and-drop on Linux (issue #855)
- [ ] Add unit tests for Server class (screen switching logic, edge mapping, clipboard forwarding)
- [ ] Add unit tests for SecureSocket / TLS handshake and fingerprint verification
- [ ] Add integration tests for ClientListener accept/reject flow
- [ ] Add tests for IPC communication (daemon mode)
- [ ] Document the internal protocol (protocol_types.h) for contributors
- [ ] Replace raw pointer management with smart pointers throughout server/client code
- [ ] Migrate deprecated Qt5 APIs (QCheckBox::stateChanged -> checkStateChanged)
- [ ] Add ARM64 / Apple Silicon CI targets

## Done

- [x] Core KVM switching functionality via mouse-edge movement and keypress
- [x] Server/client architecture with configurable screen grid layout
- [x] SSL/TLS encryption with OpenSSL (SecureSocket, fingerprint database)
- [x] Three connection security levels: PLAINTEXT, ENCRYPTED, ENCRYPTED_AUTHENTICATED
- [x] Clipboard sharing (text, HTML, bitmap formats — PNG/JPG/TIF/WEBP/BMP)
- [x] Cross-platform GUI (Qt5/Qt6) with setup wizard, server config dialog, log viewer
- [x] Zeroconf/Bonjour auto-discovery via Avahi (Linux) / dns_sd (macOS/Windows)
- [x] IPC daemon mode (Windows service / Unix daemon)
- [x] File drag-and-drop transfer between screens (partial)
- [x] Keyboard broadcasting to multiple screens simultaneously
- [x] Hotkey configuration for screen switching, lock cursor, keyboard broadcast
- [x] Windows and Linux build scripts (setup_build_linux.sh, setup_build_windows.ps1)
- [x] systemd user service and headless launcher scripts

## Blocked

- [ ] Wayland clipboard access depends on upstream compositor protocol support
- [ ] Linux DnD requires XdndAware / Wayland protocol work (issue #855)
- [ ] AltGr key combinations (Server=Linux, Client=Windows) require workarounds (issue #100)

## Releases

- v3.0.3 — current HEAD (master)
- v0.1.0 — planned 2026-06-01 — Initial stable release with Windows/macOS/Linux support

## Deep Code Analysis

### Architecture Summary

```
src/
├── lib/                    # Core libraries (static)
│   ├── arch/               # OS abstraction (POSIX/Win32): threads, networking, logging, daemon
│   ├── base/               # Event system, string utils, stopwatch, smart containers
│   ├── client/             # Client proxy implementation
│   ├── common/             # Shared utilities
│   ├── inputleap/          # Protocol, keymap, clipboard, app framework, Screen abstraction
│   ├── io/                 # Stream buffer, stream filter, filesystem abstraction
│   ├── ipc/                # IPC for daemon ↔ GUI communication
│   ├── mt/                 # Threading primitives
│   ├── net/                # TCP/SSL sockets, socket multiplexer, fingerprint DB
│   ├── platform/           # Platform implementations (XWindows, OSX, Win32, libei/portal)
│   └── server/             # Server core: Config, ClientListener, Server, InputFilter
├── client/                 # input-leapc binary entry point
├── server/                 # input-leaps binary entry point
├── gui/                    # Qt GUI (input-leap) with setup wizard, config dialogs
├── daemon/                 # Windows daemon (Win32 only)
└── test/                   # Unit + integration tests (gtest/gmock)
```

### Security Analysis

**Strengths:**
- SSL/TLS via OpenSSL with certificate fingerprint pinning (FingerprintDatabase)
- Three-tier security model: PLAINTEXT / ENCRYPTED / ENCRYPTED_AUTHENTICATED
- Clean environment isolation in launcher scripts (env -i)

**Concerns:**
1. **PLAINTEXT mode exists** — Connections can fall back to no encryption. Should emit loud warnings or be disabled by default.
2. **Clipboard data sent in cleartext** within the protocol when encryption is off — keyboard input and clipboard contents are sensitive.
3. **No rate limiting on client connections** — ClientListener accepts unlimited connections. A malicious actor could DoS the server.
4. **Fingerprint trust-on-first-use (TOFU)** — No certificate authority or pre-shared key option. First connection is always trusted.
5. **Hardcoded server IP** in systemd service file (input-leap-client.service has INPUT_LEAP_SERVER=10.0.0.18) — should use hostname or mDNS discovery.
6. **No authentication token** — Any client that knows the server IP can attempt connection. Consider adding a shared secret / password.
7. **File transfer path traversal risk** — Server writes received files to a "drop directory" without sanitizing filenames (send_file_thread / write_to_drop_dir_thread).

### Performance Considerations

1. **Socket multiplexer is single-threaded** — All I/O goes through one SocketMultiplexer. Under heavy clipboard/file transfer load this could bottleneck.
2. **Clipboard data is fully buffered in memory** — m_receivedFileData and clipboard m_data[] hold entire payloads. Large clipboard transfers could spike memory.
3. **No compression** — Clipboard and file transfer data is sent uncompressed. For large bitmaps (screenshots), this wastes bandwidth.
4. **Polling-based mouse position tracking** — XWindowsScreen uses XQueryPointer which is known to be slow. XInput2 would be better.
5. **std::map for client lookup** — ClientList uses std::map<string, BaseClientProxy*>. For small numbers of clients this is fine, but unordered_map would be marginally faster.

### Test Coverage Gaps

**Existing tests (src/test/):**
- Unit: ArgParser, KeyMap, KeyState, Clipboard, String, SecureUtils, FingerprintDatabase, IpcLogOutputter
- Integration: XWindowsScreen/Clipboard/KeyState/ScreenSaver, Network, IPC, OSXScreen/KeyState/Clipboard, MSWindowsKeyState/Clipboard

**Missing tests:**
- Server class (the main switching logic — most complex class)
- ClientListener (connection accept/reject/handshake)
- InputFilter (hotkey/action mapping)
- Config (screen layout parsing, validation)
- ClientProxy / ClientProxy1_6 (protocol negotiation)
- SecureSocket (TLS handshake, certificate verification)
- StreamChunker / PacketStreamFilter (file/clipboard chunking)
- GUI components (only KeySequence and Hotkey tests exist)

### Recommended New Features

1. **Wayland-native clipboard** — Biggest user-facing gap. Requires compositor cooperation.
2. **Auto-discovery improvements** — Make mDNS/Bonjour the default connection method; remove need for manual IP entry.
3. **Configuration profiles** — Allow switching between different screen layouts (home, office, etc.)
4. **Per-screen DPI awareness** — Handle mixed-DPI multi-monitor setups properly.
5. **Wake-on-LAN integration** — Wake sleeping client machines when cursor approaches their screen edge.
6. **Encryption by default** — Deprecate PLAINTEXT mode; auto-generate certs on first run.
7. **Shared clipboard history** — Keep a clipboard ring across machines.
8. **Audio routing** — Optional audio forwarding when switching screens (like Synergy 2 attempted).
9. **Connection health dashboard** — Show latency, bandwidth, encryption status per client in the GUI.
10. **REST API / CLI control** — Expose server state (connected clients, active screen) via a local socket or REST endpoint for scripting.

### Architecture Improvement Recommendations

1. **Smart pointer migration** — Server.h raw pointers (m_primaryClient, m_active, m_screen) should be std::unique_ptr/shared_ptr.
2. **Event system modernization** — The custom IEventQueue could use std::function callbacks or a modern event library.
3. **Protocol versioning** — protocol_types.h defines version numbers but there's no graceful version negotiation for mixed-version deployments.
4. **Separate transport from protocol** — Network I/O (net/) and protocol logic (inputleap/) are loosely coupled but could be fully separated for testability.
5. **Dependency injection** — Many classes take IEventQueue* and other interfaces but construct dependencies inline. A DI container would improve testability.
6. **Logging framework** — Custom IPC-based logging. Consider spdlog or similar for structured logging with levels.
7. **Build system** — GLOB-based source collection (file(GLOB sources "*.cpp")) is fragile; CMake recommends explicit source lists.

## Notes

- Input Leap is a fork/continuation of Synergy 1.x simplicity; not compatible with Synergy protocol
- All development and communication happens in the open via GitHub issues and LiberaChat IRC (#inputleap, #inputleap-dev)
- The project uses towncrier for release note management (see doc/newsfragments/)
- External dependencies: gulrak-filesystem (C++17 filesystem backport), Google Test/Mock
- Build requires: CMake 3.21+, Qt6 (or Qt5), OpenSSL 1.1.1+, X11 libs (Linux), Avahi/dns_sd (GUI)
