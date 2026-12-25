import IKonaDomain

public enum MonitorIslandActivity {
    public static let id: IslandActivity.ID = "monitor"
}

/// Registers Monitor as a compact, interactive island activity.
public protocol OpenMonitorUseCase: UseCase<Void, Void> {}
