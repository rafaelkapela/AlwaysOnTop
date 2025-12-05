import Cocoa
import ScreenCaptureKit
import AVFoundation

/// FloatingOverlay creates a floating window that mirrors another app's window
/// using ScreenCaptureKit. This allows the window to stay "on top" without
/// actually modifying the target window's level (which macOS doesn't allow).
@available(macOS 12.3, *)
class FloatingOverlay: NSObject, SCStreamDelegate, SCStreamOutput {

    private var overlayWindow: NSWindow?
    private var imageView: NSImageView?
    private var stream: SCStream?
    private var targetWindowID: CGWindowID = 0
    private var isCapturing = false
    private var updateTimer: Timer?

    // Track original window position/size
    private var lastWindowFrame: CGRect = .zero

    override init() {
        super.init()
    }

    /// Start capturing and displaying a floating overlay for the given window
    func startOverlay(for windowID: CGWindowID, windowFrame: CGRect) {
        print("FloatingOverlay: Starting overlay for windowID: \(windowID)")

        self.targetWindowID = windowID
        self.lastWindowFrame = windowFrame

        // Create the overlay window
        createOverlayWindow(frame: windowFrame)

        // Start screen capture
        Task {
            await startCapture(windowID: windowID)
        }

        // Start timer to track window position changes
        startPositionTracking()
    }

    /// Stop the overlay and clean up
    func stopOverlay() {
        print("FloatingOverlay: Stopping overlay")

        // Stop timer first
        updateTimer?.invalidate()
        updateTimer = nil
        isCapturing = false

        // Stop capture stream (fire and forget)
        stream?.stopCapture { _ in }
        stream = nil

        // Close window on main thread - simple approach
        DispatchQueue.main.async { [weak self] in
            guard let window = self?.overlayWindow else {
                print("FloatingOverlay: No window to close")
                return
            }

            print("FloatingOverlay: Hiding overlay window")

            // Just hide it - don't try to destroy
            window.alphaValue = 0
            window.orderOut(nil)

            // Clear references
            self?.imageView = nil
            self?.overlayWindow = nil

            print("FloatingOverlay: Window hidden")
        }
    }

    // MARK: - Private Methods

    private func createOverlayWindow(frame: CGRect) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            // Find the screen that contains this window
            var targetScreen = NSScreen.main ?? NSScreen.screens.first!
            for screen in NSScreen.screens {
                if screen.frame.contains(CGPoint(x: frame.midX, y: frame.midY)) {
                    targetScreen = screen
                    break
                }
            }

            // CGWindow coordinates: origin at top-left of main display
            // NSWindow coordinates: origin at bottom-left of screen
            // Convert Y coordinate
            let screenFrame = targetScreen.frame
            let mainScreenHeight = NSScreen.screens.first?.frame.height ?? screenFrame.height

            let windowRect = NSRect(
                x: frame.origin.x,
                y: mainScreenHeight - frame.origin.y - frame.height,
                width: frame.width,
                height: frame.height
            )

            print("FloatingOverlay: CGRect frame: \(frame)")
            print("FloatingOverlay: Converted NSRect: \(windowRect)")
            print("FloatingOverlay: Main screen height: \(mainScreenHeight)")

            // Create floating window
            let window = NSWindow(
                contentRect: windowRect,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )

            window.level = .floating // Use floating level
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = true
            window.ignoresMouseEvents = true // Pass through all mouse events
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            window.isReleasedWhenClosed = true

            // Create a container view with rounded corners
            let containerView = NSView(frame: NSRect(origin: .zero, size: windowRect.size))
            containerView.wantsLayer = true
            containerView.layer?.cornerRadius = 10
            containerView.layer?.masksToBounds = true
            containerView.layer?.backgroundColor = NSColor.clear.cgColor

            // Create image view to display captured frames - fill the container exactly
            let imageView = NSImageView(frame: containerView.bounds)
            imageView.imageScaling = .scaleAxesIndependently
            imageView.autoresizingMask = [.width, .height]
            imageView.wantsLayer = true
            imageView.layer?.backgroundColor = NSColor.clear.cgColor

            containerView.addSubview(imageView)
            window.contentView = containerView
            window.orderFrontRegardless()

            self.overlayWindow = window
            self.imageView = imageView

            print("FloatingOverlay: Overlay window created at \(windowRect)")
        }
    }

    private func startCapture(windowID: CGWindowID) async {
        do {
            // Get shareable content
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)

            // Find our target window
            guard let targetWindow = content.windows.first(where: { $0.windowID == windowID }) else {
                print("FloatingOverlay: Could not find window with ID \(windowID)")
                print("FloatingOverlay: Available windows: \(content.windows.map { "\($0.windowID): \($0.title ?? "untitled")" })")
                return
            }

            print("FloatingOverlay: Found target window: \(targetWindow.title ?? "untitled")")

            // Create filter for single window capture
            let filter = SCContentFilter(desktopIndependentWindow: targetWindow)

            // Configure stream - use the window's actual size
            let config = SCStreamConfiguration()
            let scaleFactor = NSScreen.main?.backingScaleFactor ?? 2.0
            config.width = Int(targetWindow.frame.width * scaleFactor)
            config.height = Int(targetWindow.frame.height * scaleFactor)
            config.minimumFrameInterval = CMTime(value: 1, timescale: 30) // 30 fps
            config.queueDepth = 3
            config.showsCursor = true
            config.capturesAudio = false
            config.scalesToFit = true

            // Exclude window shadow from capture
            if #available(macOS 14.0, *) {
                config.ignoreShadowsDisplay = true
                config.ignoreShadowsSingleWindow = true
            }

            // Use pixel format that handles transparency better
            config.pixelFormat = kCVPixelFormatType_32BGRA

            print("FloatingOverlay: Capture config - width: \(config.width), height: \(config.height)")

            // Create and start stream
            let stream = SCStream(filter: filter, configuration: config, delegate: self)
            try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: .main)
            try await stream.startCapture()

            self.stream = stream
            self.isCapturing = true

            print("FloatingOverlay: Screen capture started successfully")

        } catch {
            print("FloatingOverlay: Failed to start capture: \(error)")
        }
    }

    private func startPositionTracking() {
        // Poll for window position changes
        updateTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.updateWindowPosition()
        }
    }

    private func updateWindowPosition() {
        // Get current window info
        guard let windowInfo = CGWindowListCopyWindowInfo([.optionIncludingWindow], targetWindowID) as? [[String: Any]],
              let info = windowInfo.first,
              let bounds = info[kCGWindowBounds as String] as? [String: CGFloat] else {
            return
        }

        let newFrame = CGRect(
            x: bounds["X"] ?? 0,
            y: bounds["Y"] ?? 0,
            width: bounds["Width"] ?? 0,
            height: bounds["Height"] ?? 0
        )

        // Update overlay position if window moved
        if newFrame != lastWindowFrame {
            lastWindowFrame = newFrame

            DispatchQueue.main.async { [weak self] in
                guard let self = self, let window = self.overlayWindow else { return }

                let screenFrame = NSScreen.main?.frame ?? .zero
                let windowRect = NSRect(
                    x: newFrame.origin.x,
                    y: screenFrame.height - newFrame.origin.y - newFrame.height,
                    width: newFrame.width,
                    height: newFrame.height
                )

                window.setFrame(windowRect, display: true)
            }
        }
    }

    // MARK: - SCStreamOutput

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, isCapturing else { return }

        // Convert sample buffer to NSImage
        guard let imageBuffer = sampleBuffer.imageBuffer else { return }

        let ciImage = CIImage(cvImageBuffer: imageBuffer)
        let context = CIContext()

        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return }

        let nsImage = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))

        DispatchQueue.main.async { [weak self] in
            self?.imageView?.image = nsImage
        }
    }

    // MARK: - SCStreamDelegate

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        print("FloatingOverlay: Stream stopped with error: \(error)")
        isCapturing = false
    }
}

// MARK: - Wrapper for older macOS versions
class FloatingOverlayManager {
    private var overlay: Any? // FloatingOverlay for macOS 12.3+

    var isActive: Bool {
        if #available(macOS 12.3, *) {
            return (overlay as? FloatingOverlay) != nil
        }
        return false
    }

    func startOverlay(windowID: CGWindowID, frame: CGRect) {
        if #available(macOS 12.3, *) {
            let floatingOverlay = FloatingOverlay()
            floatingOverlay.startOverlay(for: windowID, windowFrame: frame)
            overlay = floatingOverlay
        } else {
            print("FloatingOverlayManager: ScreenCaptureKit requires macOS 12.3+")
        }
    }

    func stopOverlay() {
        if #available(macOS 12.3, *) {
            if let floatingOverlay = overlay as? FloatingOverlay {
                floatingOverlay.stopOverlay()
                // Delay clearing the reference to allow async window close to complete
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                    self?.overlay = nil
                }
            }
        }
    }
}
