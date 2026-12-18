import IKonaDomain

public struct DefaultRequestMediaKeyAccessUseCase: RequestMediaKeyAccessUseCase {
    private let mediaKeySource: any MediaKeySource

    public init(mediaKeySource: any MediaKeySource) {
        self.mediaKeySource = mediaKeySource
    }

    public func execute(_ command: Void) async throws {
        await mediaKeySource.requestAccess()
    }
}
