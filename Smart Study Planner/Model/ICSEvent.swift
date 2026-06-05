import Foundation

struct ICSEvent {
    let uid:         String
    let summary:     String
    let startDate:   Date
    let endDate:     Date?
    let description: String
    let location:    String?
}

struct ICSParser {
    static let neptunURL =
        "https://neptun.bme.hu/hallgatoi/api/Calendar/CalendarExportFileToSyncronization" +
        "?id=55BE381C1E045C8CA3DF6F19266B64D674003DCC9FCB6917.ics"

    private static let examKeywords = [
        "vizsga", "pótvizsga",
        "zh", "zárthelyi",
    ]


    static func fetchExams() async throws -> [ICSEvent] {
        var url = URL(string: neptunURL)

        var request = URLRequest(url: url!,
                                 cachePolicy: .reloadIgnoringLocalCacheData,
                                 timeoutInterval: 30)
        request.setValue("text/calendar", forHTTPHeaderField: "Accept")

        let data: Data
        do {
            (data, _) = try await URLSession.shared.data(for: request)
        }


        guard let raw = String(data: data, encoding: .utf8)
                     ?? String(data: data, encoding: .isoLatin1)
                ?? String(data: data, encoding: .windowsCP1250) else { return [] }

        return parse(raw).filter(isExamEvent)
    }

    static func parse(_ icsString: String) -> [ICSEvent] {
        let unfolded = icsString
            .replacingOccurrences(of: "\r\n ", with: "")
            .replacingOccurrences(of: "\r\n\t", with: "")
            .replacingOccurrences(of: "\r\n",   with: "\n")
            .replacingOccurrences(of: "\n ",    with: "")
            .replacingOccurrences(of: "\n\t",   with: "")

        var events:   [ICSEvent]          = []
        var inEvent   = false
        var props:    [String: Property]  = [:]

        for line in unfolded.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            switch trimmed {
            case "BEGIN:VEVENT":
                inEvent = true
                props   = [:]
            case "END:VEVENT":
                inEvent = false
                if let event = buildEvent(from: props) { events.append(event) }
            default:
                if inEvent, let prop = parseProperty(trimmed) {
                    props[prop.name] = prop
                }
            }
        }
        return events
    }

    private struct Property {
        let name:   String
        let params: [String: String]
        let value:  String
    }

    private static func parseProperty(_ line: String) -> Property? {
        guard !line.isEmpty,
              let colonRange = line.range(of: ":") else { return nil }

        let keyPart = String(line[line.startIndex ..< colonRange.lowerBound])
        let value   = unescape(String(line[colonRange.upperBound...]))

        let segments = keyPart.split(separator: ";", omittingEmptySubsequences: true)
        guard let name = segments.first.map({ String($0).uppercased() }) else { return nil }

        var params: [String: String] = [:]
        for seg in segments.dropFirst() {
            let kv = seg.split(separator: "=", maxSplits: 1)
            if kv.count == 2 { params[String(kv[0]).uppercased()] = String(kv[1]) }
        }
        return Property(name: name, params: params, value: value)
    }

    private static func buildEvent(from props: [String: Property]) -> ICSEvent? {
        guard
            let uid     = props["UID"]?.value,     !uid.isEmpty,
            let summary = props["SUMMARY"]?.value, !summary.isEmpty,
            let dtProp  = props["DTSTART"],
            let start   = parseDate(dtProp.value, params: dtProp.params)
        else { return nil }

        return ICSEvent(
            uid:         uid,
            summary:     summary,
            startDate:   start,
            endDate:     props["DTEND"].flatMap { parseDate($0.value, params: $0.params) },
            description: props["DESCRIPTION"]?.value ?? "",
            location:    props["LOCATION"]?.value
        )
    }

    private static func parseDate(_ value: String, params: [String: String]) -> Date? {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")

        
        if params["VALUE"] == "DATE" || (value.count == 8 && !value.contains("T")) {
            fmt.dateFormat = "yyyyMMdd"
            fmt.timeZone   = .current
            return fmt.date(from: value)
        }

        fmt.dateFormat = "yyyyMMdd'T'HHmmss"

        if value.hasSuffix("Z") {                        
            fmt.timeZone = TimeZone(identifier: "UTC")
            return fmt.date(from: String(value.dropLast()))
        } else if let tzid = params["TZID"] {
            fmt.timeZone = TimeZone(identifier: tzid) ?? .current
        } else {
            fmt.timeZone = .current
        }
        return fmt.date(from: value)
    }

    private static func unescape(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\n",  with: "\n")
            .replacingOccurrences(of: "\\N",  with: "\n")
            .replacingOccurrences(of: "\\,",  with: ",")
            .replacingOccurrences(of: "\\;",  with: ";")
            .replacingOccurrences(of: "\\\\", with: "\\")
    }

    private static func isExamEvent(_ event: ICSEvent) -> Bool {
        let lower = event.summary.lowercased()
        return examKeywords.contains { lower.contains($0) }
    }
}
