import SwiftUI

extension SnsPlatform {
    var displayName: String {
        switch self {
        case .threads:
            return Strings.SnsLink.Platform.threads
        case .instagram:
            return Strings.SnsLink.Platform.instagram
        }
    }
}

struct SnsPlatformLogo: View {
    let platform: SnsPlatform

    var body: some View {
        ZStack {
            background
            logo
                .resizable()
                .frame(width: 22, height: 22)
        }
        .frame(width: 40, height: 40)
        .clipShape(Circle())
    }

    private var logo: Image {
        switch platform {
        case .threads:
            return Assets.icLogoThreads.swiftUIImage
        case .instagram:
            return Assets.icLogoInstagram.swiftUIImage
        }
    }

    @ViewBuilder
    private var background: some View {
        switch platform {
        case .threads:
            Color.dolorBlack
        case .instagram:
            LinearGradient(
                stops: [
                    .init(color: .instagramYellow, location: 0.143),
                    .init(color: .instagramOrange, location: 0.357),
                    .init(color: .instagramMagenta, location: 0.571),
                    .init(color: .instagramPurple, location: 0.857)
                ],
                startPoint: .bottomLeading,
                endPoint: .topTrailing
            )
        }
    }
}

struct SnsLinkRowContainer<Content: View>: View {
    let isWarning: Bool
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            content
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isWarning ? Color.pink300 : Color.gray10, lineWidth: 1)
        )
    }
}

struct SnsLinkDisconnectedRow: View {
    let platform: SnsPlatform
    let onTapConnect: () -> Void
    let onTapProfessionalAccountInfo: () -> Void

    var body: some View {
        SnsLinkRowContainer(isWarning: false) {
            HStack(spacing: 12) {
                SnsPlatformLogo(platform: platform)
                VStack(alignment: .leading, spacing: 2) {
                    Text(platform.displayName)
                        .font(.bold(size: 15))
                        .foregroundStyle(Color.gray100)
                    subtitle
                }
                .lineLimit(1)
                Spacer(minLength: 0)
                Button(action: onTapConnect) {
                    Text(Strings.SnsLink.connect)
                        .font(.bold(size: 13))
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.gray100)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

extension SnsLinkDisconnectedRow {
    @ViewBuilder
    private var subtitle: some View {
        switch platform {
        case .threads:
            Text(Strings.SnsLink.Disconnected.threads)
                .font(.regular(size: 12))
                .foregroundStyle(Color.gray50)
        case .instagram:
            HStack(spacing: 2) {
                SnsLinkProfessionalAccountBadge()
                Button(action: onTapProfessionalAccountInfo) {
                    Image(systemName: "info.circle")
                        .resizable()
                        .frame(width: 14, height: 14)
                        .foregroundStyle(Color.gray40)
                        .padding(4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Strings.SnsLink.ProfessionalGuide.title)
            }
        }
    }
}

struct SnsLinkProfessionalAccountBadge: View {
    var body: some View {
        Text(Strings.SnsLink.professionalBadge)
            .font(.bold(size: 11))
            .foregroundStyle(Color.pink500)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.pink100)
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

struct SnsLinkConnectedRow: View {
    let item: SnsLinkItem
    let onTapDisconnect: () -> Void

    var body: some View {
        SnsLinkRowContainer(isWarning: false) {
            HStack(spacing: 12) {
                SnsPlatformLogo(platform: item.platform)
                VStack(alignment: .leading, spacing: 2) {
                    SnsLinkUsernameText(username: item.username)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.dollorGreen)
                            .frame(width: 6, height: 6)
                        Text(Strings.SnsLink.connectedFormat(item.platform.displayName))
                            .font(.regular(size: 12))
                            .foregroundStyle(Color.gray50)
                    }
                }
                .lineLimit(1)
                Spacer(minLength: 0)
                SnsLinkDisconnectButton(action: onTapDisconnect)
            }
        }
    }
}

struct SnsLinkExpiredRow: View {
    let item: SnsLinkItem
    let onTapReconnect: () -> Void
    let onTapDisconnect: () -> Void

    var body: some View {
        SnsLinkRowContainer(isWarning: true) {
            HStack(spacing: 12) {
                SnsPlatformLogo(platform: item.platform)
                VStack(alignment: .leading, spacing: 2) {
                    SnsLinkUsernameText(username: item.username)
                    Text(Strings.SnsLink.expired)
                        .font(.medium(size: 12))
                        .foregroundStyle(Color.pink500)
                }
                .lineLimit(1)
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    SnsLinkDisconnectButton(action: onTapDisconnect)
                    Button(action: onTapReconnect) {
                        Text(Strings.SnsLink.reconnect)
                            .font(.bold(size: 13))
                            .lineLimit(1)
                            .fixedSize()
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.pinkMain)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }
            Text(Strings.SnsLink.expiredGuideFormat(item.platform.displayName))
                .font(.regular(size: 12))
                .foregroundStyle(Color.pink500)
                .lineSpacing(3)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.pink100)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

struct SnsLinkUsernameText: View {
    let username: String

    var body: some View {
        Text("@\(username)")
            .font(.bold(size: 15))
            .foregroundStyle(Color.gray100)
            .truncationMode(.tail)
    }
}

struct SnsLinkDisconnectButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(Strings.SnsLink.disconnect)
                .font(.medium(size: 13))
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(Color.gray70)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.gray20, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    VStack(spacing: 12) {
        SnsLinkDisconnectedRow(platform: .threads, onTapConnect: {}, onTapProfessionalAccountInfo: {})
        SnsLinkDisconnectedRow(platform: .instagram, onTapConnect: {}, onTapProfessionalAccountInfo: {})
        SnsLinkConnectedRow(item: .preview(platform: .threads, status: .connected), onTapDisconnect: {})
        SnsLinkExpiredRow(item: .preview(platform: .instagram, status: .expired), onTapReconnect: {}, onTapDisconnect: {})
    }
    .padding(20)
}
