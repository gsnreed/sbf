import SwiftUI

@main
struct BoatLicenceApp: App {
    @State private var model = AppModel.live()
    @State private var support = SupportStore()
    @State private var funding = FundingTracker()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(support)
                .environment(funding)
        }
    }
}
