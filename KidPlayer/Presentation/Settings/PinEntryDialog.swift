import SwiftUI

enum PinDialogMode {
    case setup    // First time: enter + confirm
    case verify   // Enter PIN to access settings
    case change   // Verify old, then enter + confirm new
}

/// PIN entry dialog with large kid-friendly numeric keypad.
/// Auto-submits on 4th digit. Handles setup (confirm), verify, and change modes.
struct PinEntryDialog: View {
    let mode: PinDialogMode
    let onPinEntered: (String) -> Void
    let onDismiss: () -> Void
    var errorMessage: String? = nil

    @State private var pin = ""
    @State private var confirmPin = ""
    @State private var isConfirmPhase = false
    @State private var mismatchError = false
    @State private var oldPinVerified = false

    private var title: String {
        switch mode {
        case .setup: return isConfirmPhase ? "Confirm PIN" : "Create PIN"
        case .verify: return "Enter PIN"
        case .change:
            if !oldPinVerified { return "Enter Current PIN" }
            return isConfirmPhase ? "Confirm New PIN" : "Enter New PIN"
        }
    }

    private var subtitle: String {
        switch mode {
        case .setup: return isConfirmPhase ? "Enter the same PIN again" : "Set a 4-digit PIN to protect settings"
        case .verify: return "Enter your parent PIN"
        case .change:
            if !oldPinVerified { return "Verify your current PIN first" }
            return isConfirmPhase ? "Enter the same PIN again" : "Choose a new 4-digit PIN"
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                // Lock icon
                Image(systemName: "lock.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(Color.kidPlayerPrimary)

                // Title
                Text(title)
                    .font(.title2.weight(.bold))

                // Subtitle
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                // PIN dots
                HStack(spacing: 16) {
                    ForEach(0..<4, id: \.self) { index in
                        Circle()
                            .fill(index < pin.count ? Color.kidPlayerPrimary : Color.gray.opacity(0.3))
                            .frame(width: 20, height: 20)
                            .overlay(
                                Circle()
                                    .stroke(Color.kidPlayerPrimary.opacity(0.5), lineWidth: 2)
                            )
                    }
                }
                .padding(.vertical, 8)
                .accessibilityLabel("\(pin.count) of 4 digits entered")

                // Error message
                if mismatchError {
                    Text("PINs don't match. Please try again.")
                        .font(.subheadline)
                        .foregroundStyle(Color.kidPlayerError)
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundStyle(Color.kidPlayerError)
                }

                // Numeric keypad
                numericKeypad

                // Cancel button
                Button("Cancel") {
                    onDismiss()
                }
                .foregroundStyle(.secondary)
            }
            .padding(32)
            .frame(maxWidth: 360)
            .background(Color.kidPlayerSurface)
            .clipShape(RoundedRectangle(cornerRadius: KPDimensions.dialogCornerRadius))
            .shadow(radius: 20)
        }
        .onChange(of: pin) { _, newPin in
            if newPin.count > 0 { mismatchError = false }

            guard newPin.count == 4 else { return }

            switch mode {
            case .setup:
                handleSetupPin()
            case .verify:
                onPinEntered(newPin)
                pin = ""
            case .change:
                if !oldPinVerified {
                    onPinEntered(newPin) // Verify old PIN
                    pin = ""
                } else {
                    handleSetupPin() // Same flow as setup for new PIN
                }
            }
        }
    }

    private func handleSetupPin() {
        if !isConfirmPhase {
            confirmPin = pin
            isConfirmPhase = true
            pin = ""
        } else {
            if pin == confirmPin {
                onPinEntered(pin)
                pin = ""
                confirmPin = ""
                isConfirmPhase = false
            } else {
                mismatchError = true
                pin = ""
                confirmPin = ""
                isConfirmPhase = false
            }
        }
    }

    // MARK: - Keypad

    private var numericKeypad: some View {
        VStack(spacing: 12) {
            ForEach(0..<3) { row in
                HStack(spacing: 12) {
                    ForEach(1...3, id: \.self) { col in
                        let number = row * 3 + col
                        keypadButton(String(number))
                    }
                }
            }
            // Bottom row: empty, 0, backspace
            HStack(spacing: 12) {
                Color.clear.frame(width: 80, height: 64)

                keypadButton("0")

                Button {
                    if !pin.isEmpty { pin.removeLast() }
                } label: {
                    Image(systemName: "delete.backward.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(.primary)
                        .frame(width: 80, height: 64)
                }
                .accessibilityLabel("Delete")
            }
        }
    }

    private func keypadButton(_ digit: String) -> some View {
        Button {
            guard pin.count < 4 else { return }
            pin += digit
        } label: {
            Text(digit)
                .font(.title.weight(.semibold))
                .frame(width: 80, height: 64)
                .background(Color.gray.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .foregroundStyle(.primary)
    }
}
