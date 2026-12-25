import IKonaDomain

/// Watches the battery and Low Power Mode until cancelled, and shows a short island notice when the
/// Mac starts charging, falls to the low battery threshold or turns on Low Power Mode.
public protocol MonitorBatteryUseCase: UseCase<Void, Void> {}
