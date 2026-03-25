import Foundation

struct ParentalControls: Equatable {
    let isPinSet: Bool
    let screenTimeConfig: ScreenTimeConfig
    let accessSchedule: AccessSchedule?
    let contentFiltering: ContentFiltering
}

struct ScreenTimeConfig: Equatable {
    var isEnabled: Bool
    var dailyLimitMinutes: Int
    var usedTodayMinutes: Int
    var lastResetDate: String // yyyy-MM-dd

    static let `default` = ScreenTimeConfig(
        isEnabled: false,
        dailyLimitMinutes: 60,
        usedTodayMinutes: 0,
        lastResetDate: ""
    )

    var remainingMinutes: Int {
        max(0, dailyLimitMinutes - usedTodayMinutes)
    }

    var isLimitReached: Bool {
        isEnabled && usedTodayMinutes >= dailyLimitMinutes
    }
}

struct AccessSchedule: Equatable {
    var isEnabled: Bool
    var startTime: String // HH:mm
    var endTime: String   // HH:mm
    var allowedDays: Set<AppDayOfWeek>

    func isCurrentTimeAllowed() -> Bool {
        guard isEnabled else { return true }

        let calendar = Calendar.current
        let now = Date()

        // Check day
        let weekday = calendar.component(.weekday, from: now)
        guard let currentDay = AppDayOfWeek.from(calendarWeekday: weekday) else { return true }
        guard allowedDays.contains(currentDay) else { return false }

        // Check time window
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        guard let start = formatter.date(from: startTime),
              let end = formatter.date(from: endTime) else { return true }

        let nowComponents = calendar.dateComponents([.hour, .minute], from: now)
        let startComponents = calendar.dateComponents([.hour, .minute], from: start)
        let endComponents = calendar.dateComponents([.hour, .minute], from: end)

        let nowMinutes = (nowComponents.hour ?? 0) * 60 + (nowComponents.minute ?? 0)
        let startMinutes = (startComponents.hour ?? 0) * 60 + (startComponents.minute ?? 0)
        let endMinutes = (endComponents.hour ?? 0) * 60 + (endComponents.minute ?? 0)

        return nowMinutes >= startMinutes && nowMinutes <= endMinutes
    }
}

enum AppDayOfWeek: String, CaseIterable, Codable, Hashable {
    case monday, tuesday, wednesday, thursday, friday, saturday, sunday

    var shortName: String {
        switch self {
        case .monday: "Mon"
        case .tuesday: "Tue"
        case .wednesday: "Wed"
        case .thursday: "Thu"
        case .friday: "Fri"
        case .saturday: "Sat"
        case .sunday: "Sun"
        }
    }

    static func from(calendarWeekday: Int) -> AppDayOfWeek? {
        switch calendarWeekday {
        case 1: .sunday
        case 2: .monday
        case 3: .tuesday
        case 4: .wednesday
        case 5: .thursday
        case 6: .friday
        case 7: .saturday
        default: nil
        }
    }
}

struct ContentFiltering: Equatable {
    var isEnabled: Bool
    var ageRating: AgeRating
}

enum AgeRating: String, CaseIterable, Codable {
    case all = "ALL"
    case kidsUnder5 = "KIDS_UNDER_5"
    case kids5to7 = "KIDS_5_TO_7"
    case kids8to12 = "KIDS_8_TO_12"
    case teens13Plus = "TEENS_13_PLUS"
}

enum AccessRestriction: Equatable {
    case allowed
    case timeLimitReached
    case outsideSchedule
}

enum PinVerificationResult {
    case success
    case failure
    case notSet
}
