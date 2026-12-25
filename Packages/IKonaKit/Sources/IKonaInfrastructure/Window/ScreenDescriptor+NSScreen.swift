import AppKit

extension ScreenDescriptor {
    /// Reads the frame and the camera housing of `screen`.
    init(screen: NSScreen, isMain: Bool) {
        let displayID = screen.connectedDisplay?.id
        let notchHeight = screen.safeAreaInsets.top
        guard notchHeight > 0,
              let leftArea = screen.auxiliaryTopLeftArea,
              let rightArea = screen.auxiliaryTopRightArea
        else {
            self.init(displayID: displayID, frame: screen.frame, isMain: isMain, notchSize: nil)
            return
        }
        let notchWidth = screen.frame.width - leftArea.width - rightArea.width
        self.init(displayID: displayID, frame: screen.frame, isMain: isMain,
                  notchSize: CGSize(width: notchWidth, height: notchHeight))
    }
}
