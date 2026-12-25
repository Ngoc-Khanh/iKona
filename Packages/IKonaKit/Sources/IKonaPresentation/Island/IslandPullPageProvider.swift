import IKonaDomain
import SwiftUI

/// Offers the page a pull on the open island switches to. The host owns the gesture, the stretch, the
/// switch and the size, which is the standard expanded one; the page is drawn around the notch.
public protocol IslandPullPageProvider {
    /// The activity whose expanded content is this same page, so a pull there shows the home content.
    var pullPageActivityKind: IslandActivityKind { get }
    /// Without a page the island neither stretches nor switches.
    var isPullPageAvailable: Bool { get }
    func pullPage() -> AnyView
}
