import SwiftUI
import ClankerKit

@main
struct SurfaceAuthApp: App {
    var body: some Scene {
        WindowGroup {
            if CommandLine.arguments.contains("--resolve"), let member = PhoneNumber("4155550123") {
                Home(member: member)
            } else if CommandLine.arguments.contains("--payment") {
                PaymentExample()
            } else if CommandLine.arguments.contains("--quick-capture") {
                QuickCapture()
            } else {
                AuthExample()
            }
        }
    }
}

extension Color {
    static let paper = Color(red: 0.99, green: 0.982, blue: 0.963)
    static let ink = Color(red: 0.11, green: 0.095, blue: 0.09)
    static let caption = Color(red: 0.39, green: 0.37, blue: 0.35)
    static let ember = Color(red: 0.95, green: 0.26, blue: 0.09)
}

struct AuthExample: View {
    @State private var member: PhoneNumber?

    var body: some View {
        if let member {
            Home(member: member)
        } else {
            Surface(fill: .paper, buttonFill: .green, dragToDismiss: false, onHandoff: { member = $0 }) {
                Image(systemName: "message.fill")
                    .font(.system(size: 39))
                    .foregroundStyle(.white)
                    .frame(width: 80, height: 80)
                    .accessibilityLabel("Sign in")
            } content: { actions in
                SignInSheet(actions: actions)
            }
            .environment(\.colorScheme, .light)
            .background { Artwork().ignoresSafeArea() }
            .preferredColorScheme(.dark)
        }
    }
}

#Preview("Cold start") {
    AuthExample()
}
