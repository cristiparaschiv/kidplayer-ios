import SwiftUI

/// Server configuration and authentication screen.
/// Allows users to connect to their Jellyfin server.
struct SetupScreen: View {
    @Environment(DependencyContainer.self) private var deps
    let onSetupComplete: () -> Void

    @State private var viewModel: SetupViewModel?
    @FocusState private var focusedField: SetupField?

    enum SetupField: Hashable {
        case serverUrl, username, password
    }

    var body: some View {
        let vm = viewModel ?? SetupViewModel(repository: deps.jellyfinRepository)

        ScrollView {
            VStack(spacing: 0) {
                Spacer().frame(height: 32)

                // App icon
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 96))
                    .foregroundStyle(Color.kidPlayerPrimary)

                Spacer().frame(height: 24)

                // Title
                Text("Welcome to Kid Player")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Color.kidPlayerPrimary)
                    .multilineTextAlignment(.center)

                Spacer().frame(height: 8)

                // Subtitle
                Text("Connect to your Jellyfin server to get started")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Spacer().frame(height: 40)

                // Form fields
                formFields(vm: vm)
                    .frame(maxWidth: 500)

                Spacer().frame(height: 32)

                // Buttons
                actionButtons(vm: vm)
                    .frame(maxWidth: 500)

                Spacer().frame(height: 24)

                // Divider
                dividerWithText

                Spacer().frame(height: 24)

                // Offline mode
                offlineModeButton(vm: vm)
                    .frame(maxWidth: 500)

                // Error / Success messages
                if let error = vm.errorMessage {
                    messageCard(
                        message: error,
                        icon: "exclamationmark.triangle.fill",
                        iconColor: Color.kidPlayerError,
                        backgroundColor: Color.kidPlayerErrorContainer,
                        textColor: Color.kidPlayerOnErrorContainer,
                        onDismiss: { vm.clearError() }
                    )
                    .frame(maxWidth: 500)
                    .padding(.top, 24)
                }

                if let success = vm.successMessage {
                    messageCard(
                        message: success,
                        icon: "checkmark.circle.fill",
                        iconColor: Color.kidPlayerPrimary,
                        backgroundColor: Color.kidPlayerPrimaryContainer,
                        textColor: Color.kidPlayerOnPrimaryContainer,
                        onDismiss: { vm.clearSuccess() }
                    )
                    .frame(maxWidth: 500)
                    .padding(.top, 24)
                }

                Spacer().frame(height: 32)

                // Info text
                Text("Make sure your Jellyfin server is accessible from this device")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)

                Spacer().frame(height: 32)
            }
            .padding(.horizontal, 48)
            .frame(maxWidth: .infinity)
        }
        .background(Color.kidPlayerBackground.ignoresSafeArea())
        .onAppear {
            if viewModel == nil {
                viewModel = SetupViewModel(repository: deps.jellyfinRepository)
            }
        }
        .onChange(of: vm.isAuthenticated) { _, authenticated in
            if authenticated {
                onSetupComplete()
            }
        }
    }

    // MARK: - Form Fields

    @ViewBuilder
    private func formFields(vm: SetupViewModel) -> some View {
        VStack(spacing: 16) {
            // Server URL
            HStack(spacing: 12) {
                Image(systemName: "server.rack")
                    .foregroundStyle(.secondary)
                    .frame(width: 24)

                TextField("Server URL", text: Binding(
                    get: { vm.serverUrl },
                    set: { vm.serverUrl = $0 }
                ), prompt: Text("https://jellyfin.example.com"))
                .textContentType(.URL)
                .keyboardType(.URL)
                .autocapitalization(.none)
                .disableAutocorrection(true)
                .focused($focusedField, equals: .serverUrl)
                .submitLabel(.next)
                .onSubmit { focusedField = .username }
                .disabled(vm.isLoading)

                if vm.connectionSuccess {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.kidPlayerTertiary)
                }
            }
            .padding(16)
            .background(Color.kidPlayerSurface)
            .clipShape(RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadiusSmall))
            .overlay(
                RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadiusSmall)
                    .stroke(focusedField == .serverUrl ? Color.kidPlayerPrimary : Color.gray.opacity(0.3), lineWidth: focusedField == .serverUrl ? 2 : 1)
            )

            // Username
            HStack(spacing: 12) {
                Image(systemName: "person.fill")
                    .foregroundStyle(.secondary)
                    .frame(width: 24)

                TextField("Username", text: Binding(
                    get: { vm.username },
                    set: { vm.username = $0 }
                ))
                .textContentType(.username)
                .autocapitalization(.none)
                .disableAutocorrection(true)
                .focused($focusedField, equals: .username)
                .submitLabel(.next)
                .onSubmit { focusedField = .password }
                .disabled(vm.isLoading)
            }
            .padding(16)
            .background(Color.kidPlayerSurface)
            .clipShape(RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadiusSmall))
            .overlay(
                RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadiusSmall)
                    .stroke(focusedField == .username ? Color.kidPlayerPrimary : Color.gray.opacity(0.3), lineWidth: focusedField == .username ? 2 : 1)
            )

            // Password
            HStack(spacing: 12) {
                Image(systemName: "lock.fill")
                    .foregroundStyle(.secondary)
                    .frame(width: 24)

                if vm.passwordVisible {
                    TextField("Password", text: Binding(
                        get: { vm.password },
                        set: { vm.password = $0 }
                    ))
                    .textContentType(.password)
                    .focused($focusedField, equals: .password)
                    .submitLabel(.done)
                    .onSubmit {
                        focusedField = nil
                        if vm.canAuthenticate { vm.authenticate() }
                    }
                    .disabled(vm.isLoading)
                } else {
                    SecureField("Password", text: Binding(
                        get: { vm.password },
                        set: { vm.password = $0 }
                    ))
                    .textContentType(.password)
                    .focused($focusedField, equals: .password)
                    .submitLabel(.done)
                    .onSubmit {
                        focusedField = nil
                        if vm.canAuthenticate { vm.authenticate() }
                    }
                    .disabled(vm.isLoading)
                }

                Button {
                    vm.passwordVisible.toggle()
                } label: {
                    Image(systemName: vm.passwordVisible ? "eye.fill" : "eye.slash.fill")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .background(Color.kidPlayerSurface)
            .clipShape(RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadiusSmall))
            .overlay(
                RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadiusSmall)
                    .stroke(focusedField == .password ? Color.kidPlayerPrimary : Color.gray.opacity(0.3), lineWidth: focusedField == .password ? 2 : 1)
            )
        }
    }

    // MARK: - Buttons

    @ViewBuilder
    private func actionButtons(vm: SetupViewModel) -> some View {
        VStack(spacing: 16) {
            // Connect button
            Button {
                focusedField = nil
                vm.authenticate()
            } label: {
                HStack(spacing: 12) {
                    if vm.isLoading {
                        ProgressView()
                            .tint(.white)
                        Text("Connecting...")
                    } else {
                        Image(systemName: "arrow.right.circle.fill")
                        Text("Connect to Server")
                    }
                }
                .font(.title3.weight(.semibold))
                .frame(maxWidth: .infinity)
                .frame(height: KPDimensions.touchTargetRecommended)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color.kidPlayerPrimary)
            .disabled(!vm.canAuthenticate)
            .clipShape(RoundedRectangle(cornerRadius: KPDimensions.buttonCornerRadius))

            // Test connection button
            Button {
                focusedField = nil
                vm.testConnection()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "network")
                    Text("Test Connection")
                }
                .font(.body)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(!vm.canTestConnection)
        }
    }

    // MARK: - Divider

    private var dividerWithText: some View {
        HStack {
            Rectangle()
                .frame(height: 1)
                .foregroundStyle(Color.gray.opacity(0.3))
            Text("OR")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)
            Rectangle()
                .frame(height: 1)
                .foregroundStyle(Color.gray.opacity(0.3))
        }
        .frame(maxWidth: 500)
    }

    // MARK: - Offline Mode

    @ViewBuilder
    private func offlineModeButton(vm: SetupViewModel) -> some View {
        VStack(spacing: 8) {
            Button {
                vm.enableOfflineMode()
                onSetupComplete()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "gamecontroller.fill")
                    Text("Play Games Only")
                }
                .font(.body)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(Color.kidPlayerSecondary)

            Text("Skip server setup and play educational games offline")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Message Card

    @ViewBuilder
    private func messageCard(
        message: String,
        icon: String,
        iconColor: Color,
        backgroundColor: Color,
        textColor: Color,
        onDismiss: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(iconColor)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(textColor)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .foregroundStyle(iconColor)
            }
        }
        .padding(16)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: KPDimensions.cardCornerRadiusSmall))
    }
}
