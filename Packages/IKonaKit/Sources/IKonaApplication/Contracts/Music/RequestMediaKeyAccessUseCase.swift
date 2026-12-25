import IKonaDomain

/// Asks the user for the Accessibility access media keys need. The answer arrives through
/// `ObserveMediaKeyAccessUseCase`.
public protocol RequestMediaKeyAccessUseCase: UseCase<Void, Void> {}
