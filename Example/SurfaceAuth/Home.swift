import SwiftUI

struct Home: View {
    let member: PhoneNumber
    @State private var visible = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            HStack(alignment: .top) {
                Text("Welcome\nhome.")
                    .font(.system(size: 72, weight: .semibold))
                    .tracking(-4)
                    .lineSpacing(-8)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("home")
                Spacer(minLength: 0)
                HelpFlag(member: member)
                    .padding(.top, 10)
            }
            Spacer(minLength: 0)
            Artwork()
                .aspectRatio(1, contentMode: .fit)
                .clipShape(.circle)
                .frame(maxWidth: .infinity)
            Spacer(minLength: 0)
            HStack(spacing: 14) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.title)
                    .foregroundStyle(Color.ember)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Verified number")
                        .foregroundStyle(Color.caption)
                        .font(.subheadline)
                    Text(member.formatted)
                        .font(.headline)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .foregroundStyle(Color.ink)
        .padding(30)
        .frame(maxWidth: 600, maxHeight: .infinity, alignment: .leading)
        .opacity(visible ? 1 : 0)
        .offset(y: visible || reduceMotion ? 0 : 16)
        .frame(maxWidth: .infinity)
        .background(Color.paper.ignoresSafeArea())
        .ignoresSafeArea(.keyboard)
        .preferredColorScheme(.light)
        .onAppear {
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.48)) { visible = true }
        }
    }
}

#Preview("After handoff") {
    if let member = PhoneNumber("4155550123") {
        Home(member: member)
    }
}
