# Feature status

This document separates visual prototypes from working desktop features. A
control appearing in the shell does not mean its system integration is
complete.

## Status labels

- **Visual prototype** — layout, styling, and local interaction only.
- **Integration pending** — the interface is approved enough to connect to the
  operating system.
- **Functional** — the primary action works on the supported CachyOS setup.
- **Daily-driver ready** — failure states, hardware changes, accessibility,
  keyboard use, and recovery behavior have been tested.

## Bar and popovers

| Feature | Current status | Required before completion |
| --- | --- | --- |
| Workspace pills | Functional, polish pending | Test workspace occupancy, two-monitor assignment, hot-plugging, and keyboard/click consistency. |
| Active-window title | Functional, polish pending | Test long titles, empty workspaces, fullscreen games, and per-monitor behavior. |
| Audio pill | Functional, polish pending | Test mute, no-device, device changes, volume above 100%, and scrolling. |
| Audio popover | Functional, polish pending | Add device selection and microphone controls; test PipeWire failures and hot-plugging. |
| Clock pill | Functional | Confirm locale and format preferences. |
| Calendar popover | Visual prototype | Add optional event sources and event detail views only after the calendar design is approved. Month navigation is currently local UI state. |
| Quick-settings pill | Visual prototype | Decide which live statuses belong in the bar and add accessible status descriptions. |
| Notification pill | Visual prototype | Connect unread state to a notification server and add accessible count/status descriptions. |
| Notification center | Visual prototype | Integrate a notification server, history, dismissal, actions, grouping, persistence, and Do Not Disturb policy. |
| Notification toast | Visual prototype | Connect real notifications, urgency, actions, timeouts, placement rules, and fullscreen/game suppression. |
| Application launcher | Visual prototype | Integrate desktop entries, icon loading, fuzzy ranking, launching, usage history, multi-mode providers, keyboard activation, and error states. |
| Wi-Fi tile | Visual prototype | Integrate NetworkManager, show current network, support enable/disable, scanning, connection, password prompts, and error states. |
| Bluetooth tile | Visual prototype | Integrate BlueZ, show adapter state, support discovery, pairing, connection, battery reporting, and error states. |
| Focus mode tile | Visual prototype | Define Focus mode behavior, persistence, notification policy, and restoration. |
| Game mode tile | Visual prototype | Define compositor/performance changes, automatic activation, crash-safe restoration, and per-game exceptions. |
| Brightness slider | Visual prototype | Integrate supported backlight controls, external-monitor handling, hardware keys, and unavailable states. |
| Lock action | Visual prototype | Connect to the approved lock command and verify it under UWSM. |
| Logout action | Visual prototype | Add confirmation and connect to the active Hyprland/UWSM session safely. |
| Power action | Visual prototype | Add a session dialog with suspend, reboot, and power-off confirmation. |

## Definition of implemented

A prototype is not promoted to **Functional** merely because its happy path
works. It must use the real system state, avoid presenting false status, expose
an unavailable/error state, and have its primary mouse and keyboard interaction
tested. Features intended for release must eventually reach **Daily-driver
ready**.
