import Foundation

let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    return calendar
}()

func makeDate(_ year: Int, _ month: Int, _ day: Int,
              _ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
    var components = DateComponents()
    components.year = year
    components.month = month
    components.day = day
    components.hour = hour
    components.minute = minute
    components.second = second
    components.timeZone = utc.timeZone
    return utc.date(from: components)!
}
