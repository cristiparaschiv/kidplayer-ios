import SwiftUI

/// App-level navigation state
enum AppRoute: Hashable {
    case splash
    case setup
    case home
}

/// Root navigation coordinator
@Observable
final class AppRouter {
    var currentRoute: AppRoute = .splash

    func navigateToHome() {
        withAnimation(KPAnimations.gentle) {
            currentRoute = .home
        }
    }

    func navigateToSetup() {
        withAnimation(KPAnimations.gentle) {
            currentRoute = .setup
        }
    }

    func navigateToSplash() {
        currentRoute = .splash
    }
}
