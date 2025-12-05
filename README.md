# AlwaysOnTop

<div align="center">
  <img src="https://img.shields.io/badge/macOS-13.0+-blue?style=for-the-badge&logo=apple" alt="macOS 13.0+">
  <img src="https://img.shields.io/badge/Swift-5.5+-orange?style=for-the-badge&logo=swift" alt="Swift 5.5+">
  <img src="https://img.shields.io/github/license/rafaelkapela/AlwaysOnTop?style=for-the-badge" alt="License">
</div>

<div align="center">
  <h3>Keep your most important app always visible on macOS</h3>
  <p>A lightweight, elegant macOS application that pins any window to stay on top of all other windows with a simple keyboard shortcut.</p>
</div>

---

> **Fork Notice**: This is a fork of [AlwaysOnTop](https://github.com/itsabhishekolkha/AlwaysOnTop) originally created by [Abhishek Olkha](https://github.com/itsabhishekolkha). This version has been modified by [Rafael Kapela](https://github.com/rafaelkapela) to fix critical bugs and improve functionality.

---

## What's Fixed in This Fork

### Focus Stealing Bug (Issue #3) - FIXED

The original app had a critical bug where the pinned window would continuously steal focus from other applications, making it impossible to work in other apps while having a window pinned.

**Original behavior**: Every 0.5 seconds, the app would call `activate` on the pinned window, stealing keyboard focus.

**Fixed behavior**: This fork uses **ScreenCaptureKit** to create a floating overlay that mirrors the pinned window. The overlay stays on top visually without stealing focus, allowing you to:
- Keep a reference window visible (like Notes, documentation, or a video)
- Continue typing and working in other applications
- Pin/unpin with a single keyboard shortcut

### Technical Changes
- Removed focus-stealing `activate` calls
- Implemented ScreenCaptureKit-based floating overlay
- Added default keyboard shortcut (`Ctrl+Z`)
- Added rounded corners to overlay (macOS style)
- Fixed window shadow capture issues
- Improved overlay cleanup on unpin

---

## Features

### Core Functionality
- **One-Click Window Pinning**: Pin any application window to stay always on top
- **Smart App Selection**: Beautiful popup interface to choose which app to pin
- **Customizable Keyboard Shortcuts**: Set your preferred hotkey combination (default: `Ctrl+Z`)
- **Menu Bar Integration**: Convenient access from your menu bar
- **No Focus Stealing**: Work in other apps while keeping your pinned window visible

### Appearance
- **Theme Modes**: Choose between Light, Dark, or Auto (follows system preference)
- **Accent Colors**: Select from multiple color options to personalize your experience
- **Rounded Corners**: Modern macOS-style overlay appearance

---

## Requirements

- **macOS 13.0 (Ventura) or later** (macOS 14+ recommended for best experience)
- **Accessibility permissions** (for window management)
- **Screen Recording permissions** (for the floating overlay feature)
- **Approximately 5MB disk space**

---

## Installation

### Build from Source
```bash
git clone git@github.com:rafaelkapela/AlwaysOnTop.git
cd AlwaysOnTop
open AlwaysOnTop.xcodeproj
```
Then build and run in Xcode (`Cmd+R`).

### Grant Required Permissions

#### 1. Accessibility Permissions
1. Open **System Settings** → **Privacy & Security** → **Accessibility**
2. Click the **lock icon** and enter your password
3. Click **"+"** and add **AlwaysOnTop** from your Applications folder
4. Ensure the checkbox next to AlwaysOnTop is **checked**

#### 2. Screen Recording Permissions
1. Open **System Settings** → **Privacy & Security** → **Screen Recording**
2. Click the **lock icon** and enter your password
3. Click **"+"** and add **AlwaysOnTop**
4. Ensure the checkbox is **checked**
5. Restart AlwaysOnTop if it was already running

---

## How to Use

### Quick Start
1. **Launch AlwaysOnTop** - It will appear in your menu bar with a pin icon
2. **Press `Ctrl+Z`** to open the app selection popup
3. **Click on an app** to pin its window
4. **The window now stays on top!** You can work in other apps while it remains visible
5. **Press `Ctrl+Z` again** to unpin and remove the overlay

### Menu Bar Actions
- **Select Application**: Choose which app to pin from a submenu
- **Toggle Window Pin**: Pin or unpin the currently selected app
- **Preferences**: Access settings and customization options
- **Refresh Applications**: Update the list of running apps

### Settings
- **Launch at Login**: Automatically start AlwaysOnTop when you log in
- **Persist Last Pinned App**: Remember and restore your last pinned app after restart
- **Custom Keyboard Shortcut**: Change the default `Ctrl+Z` shortcut in preferences

---

## How It Works

Unlike the original implementation that used `activate` calls (which stole focus), this fork uses **ScreenCaptureKit** to:

1. Capture the target window's content in real-time
2. Display it in a floating overlay window at a high window level
3. Pass through all mouse events to the windows below
4. Track the original window's position and update the overlay accordingly

This approach is similar to how professional tools like BetterTouchTool implement their "Pin Window to Float on Top" feature.

---

## Known Limitations

- The overlay is a **mirror/copy** of the window, not the actual window
- Clicking on the overlay passes through to windows below (by design)
- Requires Screen Recording permission (macOS security requirement)
- Some DRM-protected content may not be captured

---

## Contributing

Contributions are welcome! Here's how you can help:

1. **Report bugs** by creating detailed GitHub issues
2. **Suggest features** through GitHub discussions
3. **Submit pull requests** for bug fixes or improvements

### Development Setup
```bash
git clone git@github.com:rafaelkapela/AlwaysOnTop.git
cd AlwaysOnTop
open AlwaysOnTop.xcodeproj
```

---

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## Credits

- **Original Author**: [Abhishek Olkha](https://github.com/itsabhishekolkha) - Created the original AlwaysOnTop app
- **Fork Maintainer**: [Rafael Kapela](https://github.com/rafaelkapela) - Fixed focus-stealing bug, implemented ScreenCaptureKit overlay

---

## Links

- **This Fork**: [github.com/rafaelkapela/AlwaysOnTop](https://github.com/rafaelkapela/AlwaysOnTop)
- **Original Repository**: [github.com/itsabhishekolkha/AlwaysOnTop](https://github.com/itsabhishekolkha/AlwaysOnTop)
- **Report Issues**: [GitHub Issues](https://github.com/rafaelkapela/AlwaysOnTop/issues)
