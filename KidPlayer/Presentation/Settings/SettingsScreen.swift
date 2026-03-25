import SwiftUI

/// Parent settings screen, accessible only after PIN verification.
struct SettingsScreen: View {
    @Environment(DependencyContainer.self) private var deps
    let onDismiss: () -> Void
    let onLogout: () -> Void

    @State private var viewModel: SettingsViewModel?

    var body: some View {
        let vm = viewModel ?? SettingsViewModel(
            parentalControlsRepo: deps.parentalControlsRepository,
            keychain: deps.keychain,
            pinManager: deps.pinManager,
            screenTimeManager: deps.screenTimeManager
        )

        NavigationStack {
            ZStack {
                if vm.isAuthenticated {
                    settingsContent(vm: vm)
                } else {
                    Color.kidPlayerBackground.ignoresSafeArea()
                    VStack(spacing: 16) {
                        ProgressView()
                        Text("Verifying PIN...")
                            .foregroundStyle(.secondary)
                    }
                }

                // PIN dialog overlay
                if vm.showPinDialog {
                    PinEntryDialog(
                        mode: vm.pinDialogMode,
                        onPinEntered: { pin in vm.handlePinEntered(pin) },
                        onDismiss: {
                            vm.dismissPinDialog()
                            if !vm.isAuthenticated { onDismiss() }
                        },
                        errorMessage: vm.pinError
                    )
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        onDismiss()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                    }
                }
                ToolbarItem(placement: .principal) {
                    Text("Parent Settings")
                        .font(.title3.weight(.bold))
                }
            }
            .toolbarBackground(Color.kidPlayerPrimary, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .onAppear {
            if viewModel == nil {
                let newVM = SettingsViewModel(
                    parentalControlsRepo: deps.parentalControlsRepository,
                    keychain: deps.keychain,
                    pinManager: deps.pinManager,
                    screenTimeManager: deps.screenTimeManager
                )
                viewModel = newVM
                newVM.load()
            }
        }
        .alert("Logout", isPresented: Binding(
            get: { vm.showLogoutConfirmation },
            set: { vm.showLogoutConfirmation = $0 }
        )) {
            Button("Cancel", role: .cancel) { }
            Button("Logout", role: .destructive) {
                vm.confirmLogout()
                onLogout()
            }
        } message: {
            Text("Are you sure you want to disconnect from the server?")
        }
    }

    // MARK: - Settings Content

    @ViewBuilder
    private func settingsContent(vm: SettingsViewModel) -> some View {
        List {
            // Playback
            Section("Playback") {
                Toggle(isOn: Binding(
                    get: { vm.autoplayEnabled },
                    set: { vm.updateAutoplay($0) }
                )) {
                    Label("Autoplay Next Video", systemImage: "play.circle")
                }

                Text("Automatically play the next video when one finishes")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Screen Time
            Section("Screen Time") {
                Toggle(isOn: Binding(
                    get: { vm.screenTimeEnabled },
                    set: { vm.updateScreenTimeEnabled($0) }
                )) {
                    Label("Enable Screen Time Limit", systemImage: "clock")
                }

                if vm.screenTimeEnabled {
                    Picker("Daily Limit", selection: Binding(
                        get: { vm.dailyLimitMinutes },
                        set: { vm.updateDailyLimit($0) }
                    )) {
                        Text("15 minutes").tag(15)
                        Text("30 minutes").tag(30)
                        Text("45 minutes").tag(45)
                        Text("1 hour").tag(60)
                        Text("1.5 hours").tag(90)
                        Text("2 hours").tag(120)
                    }

                    HStack {
                        Text("Used Today")
                        Spacer()
                        Text("\(deps.screenTimeManager.getCurrentActiveMinutes()) minutes")
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("Remaining")
                        Spacer()
                        Text("\(deps.screenTimeManager.remainingMinutes) minutes")
                            .foregroundStyle(Color.kidPlayerTertiary)
                    }

                    Button("Reset Used Time") {
                        vm.resetUsedTime()
                    }
                    .foregroundStyle(Color.kidPlayerPrimary)
                }
            }

            // Access Schedule
            Section("Access Schedule") {
                Toggle(isOn: Binding(
                    get: { vm.scheduleEnabled },
                    set: { vm.updateScheduleEnabled($0) }
                )) {
                    Label("Enable Schedule", systemImage: "calendar")
                }

                if vm.scheduleEnabled {
                    DatePicker("Start Time", selection: Binding(
                        get: { vm.scheduleStartTime },
                        set: { vm.updateStartTime($0) }
                    ), displayedComponents: .hourAndMinute)

                    DatePicker("End Time", selection: Binding(
                        get: { vm.scheduleEndTime },
                        set: { vm.updateEndTime($0) }
                    ), displayedComponents: .hourAndMinute)

                    // Day toggles
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Allowed Days")
                            .font(.subheadline)
                        HStack(spacing: 8) {
                            ForEach(AppDayOfWeek.allCases, id: \.self) { day in
                                Button {
                                    vm.toggleDay(day)
                                } label: {
                                    Text(day.shortName)
                                        .font(.caption.weight(.bold))
                                        .frame(width: 44, height: 44)
                                        .background(vm.allowedDays.contains(day) ? Color.kidPlayerPrimary : Color.gray.opacity(0.2))
                                        .foregroundStyle(vm.allowedDays.contains(day) ? .white : .primary)
                                        .clipShape(Circle())
                                }
                            }
                        }
                    }
                }
            }

            // Server
            Section("Server") {
                if let url = vm.serverUrl {
                    HStack {
                        Label("Server", systemImage: "server.rack")
                        Spacer()
                        Text(url)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                if let user = vm.username {
                    HStack {
                        Label("Logged in as", systemImage: "person")
                        Spacer()
                        Text(user)
                            .foregroundStyle(.secondary)
                    }
                }

                Button(role: .destructive) {
                    vm.logout()
                } label: {
                    Label("Logout", systemImage: "rectangle.portrait.and.arrow.right")
                }
            }

            // PIN
            Section("Security") {
                Button {
                    vm.showChangePinDialog()
                } label: {
                    Label("Change PIN", systemImage: "lock.rotation")
                }
            }

            // About
            Section("About") {
                HStack {
                    Label("Version", systemImage: "info.circle")
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}
