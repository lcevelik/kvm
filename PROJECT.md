# Input Leap — Project Tracker

## Goals

- [ ] Achieve full feature parity with Synergy 1.x across Windows, macOS, Linux, and FreeBSD by 2026-09-01
- [ ] Complete Wayland clipboard support for Linux by 2026-07-15
- [ ] Maintain hassle-free reliability with zero-configuration setup across all platforms by 2026-12-01

## In Progress

- [ ] Stabilize cross-platform input handling (keyboard/mouse) for edge-case configurations
- [ ] Improve Bonjour/auto-discovery for seamless server-client connection

## To Do

- [ ] Implement clipboard sharing for Linux/Wayland environments
- [ ] Add FreeBSD support and CI test coverage
- [ ] Improve Scroll Lock behavior documentation and user notification
- [ ] Build Flatpak and Snap packages for easier Linux distribution
- [ ] Add GitHub Actions CI/CD pipeline for automated builds across all platforms

## Done

- [x] Core KVM switching functionality via mouse-edge movement and keypress
- [x] Server/client architecture with configurable screen grid layout

## Blocked

- [ ] Wayland clipboard access depends on upstream compositor protocol support

## Releases

- v0.1.0 — planned 2026-06-01 — Initial stable release with Windows/macOS/Linux support

## Notes

- Input Leap is a fork/continuation of Synergy 1.x simplicity; not compatible with Synergy protocol
- All development and communication happens in the open via GitHub issues and LiberaChat IRC (#inputleap, #inputleap-dev)
