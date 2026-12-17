import SwiftUI

enum SnsLinkProfessionalAccountSheetMode: Equatable {
    case precheck
    case guide
    case failed
}

struct SnsLinkProfessionalAccountGuideSheet: View {
    let mode: SnsLinkProfessionalAccountSheetMode
    let isDontShowAgainChecked: Bool
    let onTapDontShowAgain: () -> Void
    let onTapConnect: () -> Void
    let onTapShowGuide: () -> Void
    let onTapOpenInstagramApp: () -> Void
    @State private var contentHeight: CGFloat = 0

    var body: some View {
        ScrollView {
            content
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 20)
                .padding(.top, 32)
                .padding(.bottom, 20)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { height in
                    contentHeight = height
                }
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents(contentHeight > 0 ? [.height(contentHeight)] : [.medium])
        .animation(.easeInOut(duration: 0.2), value: mode)
    }

    @ViewBuilder
    private var content: some View {
        switch mode {
        case .precheck:
            SnsLinkPrecheckContent(
                isDontShowAgainChecked: isDontShowAgainChecked,
                onTapDontShowAgain: onTapDontShowAgain,
                onTapConnect: onTapConnect,
                onTapShowGuide: onTapShowGuide
            )
        case .guide:
            SnsLinkProfessionalAccountGuideContent(
                title: Strings.SnsLink.ProfessionalGuide.title,
                description: Strings.SnsLink.ProfessionalGuide.description,
                onTapOpenInstagramApp: onTapOpenInstagramApp,
                onTapReconnect: onTapConnect
            )
        case .failed:
            SnsLinkProfessionalAccountGuideContent(
                title: Strings.SnsLink.ProfessionalGuide.failedTitle,
                description: Strings.SnsLink.ProfessionalGuide.failedDescription,
                onTapOpenInstagramApp: onTapOpenInstagramApp,
                onTapReconnect: onTapConnect
            )
        }
    }
}

struct SnsLinkSheetHeader: View {
    let title: String
    let description: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.bold(size: 18))
                .foregroundStyle(Color.gray100)
            Text(description)
                .font(.regular(size: 14))
                .foregroundStyle(Color.gray70)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SnsLinkPrecheckContent: View {
    let isDontShowAgainChecked: Bool
    let onTapDontShowAgain: () -> Void
    let onTapConnect: () -> Void
    let onTapShowGuide: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SnsLinkSheetHeader(
                title: Strings.SnsLink.Precheck.title,
                description: Strings.SnsLink.Precheck.description
            )
            accountTypeBox
            dontShowAgainButton
                .frame(maxWidth: .infinity)
            VStack(spacing: 8) {
                SnsLinkGuideButton(
                    title: Strings.SnsLink.Precheck.connect,
                    foreground: .white,
                    background: .gray100,
                    action: onTapConnect
                )
                SnsLinkGuideButton(
                    title: Strings.SnsLink.Precheck.showGuide,
                    foreground: .gray90,
                    background: .gray5,
                    action: onTapShowGuide
                )
            }
        }
    }

    private var accountTypeBox: some View {
        VStack(alignment: .leading, spacing: 10) {
            SnsLinkAccountTypeRow(
                isAvailable: true,
                title: Strings.SnsLink.Precheck.okTitle,
                description: Strings.SnsLink.Precheck.okDescription
            )
            SnsLinkAccountTypeRow(
                isAvailable: false,
                title: Strings.SnsLink.Precheck.noTitle,
                description: Strings.SnsLink.Precheck.noDescription
            )
            Rectangle()
                .fill(Color.gray10)
                .frame(height: 1)
            Text(Strings.SnsLink.Precheck.hint)
                .font(.regular(size: 12))
                .foregroundStyle(Color.gray50)
                .lineSpacing(3)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.gray0)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var dontShowAgainButton: some View {
        Button(action: onTapDontShowAgain) {
            HStack(spacing: 6) {
                (isDontShowAgainChecked ? Assets.icCheck.swiftUIImage : Assets.icCheckOff.swiftUIImage)
                    .resizable()
                    .frame(width: 20, height: 20)
                Text(Strings.SnsLink.Precheck.dontShowAgain)
                    .font(.regular(size: 13))
                    .foregroundStyle(Color.gray70)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isDontShowAgainChecked ? .isSelected : [])
    }
}

struct SnsLinkAccountTypeRow: View {
    let isAvailable: Bool
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: isAvailable ? "checkmark.circle.fill" : "xmark.circle.fill")
                .resizable()
                .frame(width: 18, height: 18)
                .foregroundStyle(isAvailable ? Color.dollorGreen : Color.gray30)
            Text(title)
                .font(.bold(size: 14))
                .foregroundStyle(isAvailable ? Color.gray100 : Color.gray50)
            Text(description)
                .font(.regular(size: 13))
                .foregroundStyle(isAvailable ? Color.gray70 : Color.gray50)
        }
    }
}

struct SnsLinkProfessionalAccountGuideContent: View {
    let title: String
    let description: String
    let onTapOpenInstagramApp: () -> Void
    let onTapReconnect: () -> Void

    private let steps = [
        Strings.SnsLink.ProfessionalGuide.step1,
        Strings.SnsLink.ProfessionalGuide.step2,
        Strings.SnsLink.ProfessionalGuide.step3
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SnsLinkSheetHeader(title: title, description: description)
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

#Preview("precheck") {
    SnsLinkProfessionalAccountGuideSheet(
        mode: .precheck,
        isDontShowAgainChecked: false,
        onTapDontShowAgain: {},
        onTapConnect: {},
        onTapShowGuide: {},
        onTapOpenInstagramApp: {}
    )
}

#Preview("failed") {
    SnsLinkProfessionalAccountGuideSheet(
        mode: .failed,
        isDontShowAgainChecked: false,
        onTapDontShowAgain: {},
        onTapConnect: {},
        onTapShowGuide: {},
        onTapOpenInstagramApp: {}
    )
}
