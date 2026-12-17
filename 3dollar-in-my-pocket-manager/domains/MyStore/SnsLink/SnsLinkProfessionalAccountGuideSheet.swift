import SwiftUI

struct SnsLinkProfessionalAccountGuideSheet: View {
    let onTapOpenInstagramApp: () -> Void
    let onTapReconnect: () -> Void

    private let steps = [
        Strings.SnsLink.ProfessionalGuide.step1,
        Strings.SnsLink.ProfessionalGuide.step2,
        Strings.SnsLink.ProfessionalGuide.step3
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(Strings.SnsLink.ProfessionalGuide.title)
                        .font(.bold(size: 18))
                        .foregroundStyle(Color.gray100)
                    Text(Strings.SnsLink.ProfessionalGuide.description)
                        .font(.regular(size: 14))
                        .foregroundStyle(Color.gray70)
                        .lineSpacing(4)
                }
                stepList
                Text(Strings.SnsLink.ProfessionalGuide.note)
                    .font(.regular(size: 12))
                    .foregroundStyle(Color.gray50)
                VStack(spacing: 8) {
                    SnsLinkGuideButton(
                        title: Strings.SnsLink.ProfessionalGuide.openInstagram,
                        foreground: .white,
                        background: .gray100,
                        action: onTapOpenInstagramApp
                    )
                    SnsLinkGuideButton(
                        title: Strings.SnsLink.ProfessionalGuide.reconnect,
                        foreground: .gray90,
                        background: .gray5,
                        action: onTapReconnect
                    )
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 20)
            .padding(.top, 32)
            .padding(.bottom, 20)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var stepList: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.bold(size: 11))
                        .foregroundStyle(Color.white)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(Color.gray100))
                    Text(step)
                        .font(.regular(size: 13))
                        .foregroundStyle(Color.gray90)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.gray0)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct SnsLinkGuideButton: View {
    let title: String
    let foreground: Color
    let background: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.bold(size: 15))
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(background)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    SnsLinkProfessionalAccountGuideSheet(onTapOpenInstagramApp: {}, onTapReconnect: {})
}
