import AuthenticationServices
import SwiftUI

struct SnsLinkSectionView: View {
    let viewModel: SnsLinkSectionViewModel
    let showErrorAlert: (Error) -> Void
    @Environment(\.webAuthenticationSession) private var webAuthenticationSession
    @Environment(\.openURL) private var openURL
    @State private var disconnectTarget: SnsLinkItem?
    @State private var isProfessionalAccountGuidePresented = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if viewModel.expiredPlatforms.isNotEmpty {
                SnsLinkExpiredBanner(platforms: viewModel.expiredPlatforms)
            }
            header
            ForEach(viewModel.platformGroups) { group in
                platformRows(group)
            }
            .disabled(viewModel.state.isProcessing)
            if viewModel.isAddressInputToggleVisible {
                SnsLinkAddressInputToggle(isExpanded: viewModel.state.isAddressInputExpanded) {
                    viewModel.input.didTapAddressInputToggle.send(())
                }
            }
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { viewModel.input.onAppear.send(()) }
        .onReceive(viewModel.output.route) { route in
            handleRoute(route)
        }
        .onReceive(viewModel.output.toast) { message in
            ToastManager.shared.show(message: message)
        }
        .alert(
            disconnectAlertTitle,
            isPresented: isDisconnectAlertPresented,
            presenting: disconnectTarget
        ) { item in
            Button(Strings.SnsLink.DisconnectAlert.cancel, role: .cancel) {}
            Button(Strings.SnsLink.DisconnectAlert.confirm, role: .destructive) {
                viewModel.input.didConfirmDisconnect.send(item)
            }
        } message: { item in
            Text(Strings.SnsLink.DisconnectAlert.messageFormat(item.platform.displayName))
        }
        .sheet(isPresented: $isProfessionalAccountGuidePresented) {
            SnsLinkProfessionalAccountGuideSheet(
                onTapOpenInstagramApp: {
                    viewModel.input.didTapOpenInstagramApp.send(())
                },
                onTapReconnect: {
                    isProfessionalAccountGuidePresented = false
                    viewModel.input.didTapConnect.send(.instagram)
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.white)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Strings.SnsLink.title)
                .font(.bold(size: 16))
                .foregroundStyle(Color.gray100)
            Text(Strings.SnsLink.description)
                .font(.regular(size: 13))
                .foregroundStyle(Color.gray50)
        }
    }

    @ViewBuilder
    private func platformRows(_ group: SnsLinkPlatformGroup) -> some View {
        if group.items.isEmpty {
            SnsLinkDisconnectedRow(platform: group.platform) {
                viewModel.input.didTapConnect.send(group.platform)
            }
        } else {
            ForEach(group.items) { item in
                linkedRow(item)
            }
        }
    }

    @ViewBuilder
    private func linkedRow(_ item: SnsLinkItem) -> some View {
        switch item.status {
        case .connected:
            SnsLinkConnectedRow(item: item) {
                viewModel.input.didTapDisconnect.send(item)
            }
        case .expired:
            SnsLinkExpiredRow(
                item: item,
                onTapReconnect: { viewModel.input.didTapConnect.send(item.platform) },
                onTapDisconnect: { viewModel.input.didTapDisconnect.send(item) }
            )
        }
    }

    private var disconnectAlertTitle: String {
        disconnectTarget.map { Strings.SnsLink.DisconnectAlert.titleFormat($0.platform.displayName) } ?? ""
    }

    private var isDisconnectAlertPresented: Binding<Bool> {
        Binding(
            get: { disconnectTarget != nil },
            set: { isPresented in
                if isPresented.isNot {
                    disconnectTarget = nil
                }
            }
        )
    }

    private func handleRoute(_ route: SnsLinkSectionViewModel.Route) {
        switch route {
        case .openAuthorization(let url, let callbackScheme):
            authorize(url: url, callbackScheme: callbackScheme)
        case .presentDisconnectConfirm(let item):
            disconnectTarget = item
        case .presentProfessionalAccountGuide:
            isProfessionalAccountGuidePresented = true
        case .openURL(let url, let fallbackURL):
            openURL(url) { accepted in
                if accepted.isNot, let fallbackURL {
                    openURL(fallbackURL)
                }
            }
        case .showErrorAlert(let error):
            showErrorAlert(error)
        }
    }

    private func authorize(url: URL, callbackScheme: String) {
        Task {
            do {
                let callbackURL = try await webAuthenticationSession.authenticate(
                    using: url,
                    callbackURLScheme: callbackScheme
                )
                viewModel.input.didReceiveAuthorizationCallback.send(callbackURL)
            } catch {
                viewModel.input.didCancelAuthorization.send(())
            }
        }
    }
}

struct SnsLinkExpiredBanner: View {
    let platforms: [SnsPlatform]

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Assets.icWarning.swiftUIImage
                .resizable()
                .frame(width: 20, height: 20)
            Text(Strings.SnsLink.expiredBannerFormat(platforms.map(\.displayName).joined(separator: ", ")))
                .font(.medium(size: 13))
                .foregroundStyle(Color.pink500)
                .lineSpacing(3)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.pink100)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct SnsLinkAddressInputToggle: View {
    let isExpanded: Bool
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: action) {
                HStack(spacing: 2) {
                    Text(Strings.SnsLink.AddressInput.toggle)
                        .font(.medium(size: 13))
                    Assets.icArrowDown.swiftUIImage
                        .renderingMode(.template)
                        .resizable()
                        .frame(width: 14, height: 14)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .foregroundStyle(Color.gray90)
            }
            .buttonStyle(.plain)
            if isExpanded {
                Text(Strings.SnsLink.AddressInput.guide)
                    .font(.regular(size: 12))
                    .foregroundStyle(Color.gray50)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

#Preview {
    ScrollView {
        SnsLinkSectionView(
            viewModel: SnsLinkSectionViewModel(
                config: .init(storeId: "preview", callbackScheme: "dollars-manager-dev"),
                dependency: .init(snsLinkRepository: SnsLinkPreviewRepository(links: [
                    .preview(platform: .threads, status: .connected),
                    .preview(platform: .instagram, status: .expired)
                ]))
            ),
            showErrorAlert: { _ in }
        )
    }
}
