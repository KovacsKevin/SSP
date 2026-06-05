import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {

            Group {
                switch selectedTab {
                case 0:
                    DashboardView()
                case 1:
                    ExamsView()
                case 2:
                    DailyPlanView()
                case 3:
                    SemesterView()
                case 4:
                    NotificationsView()
                default:
                    DashboardView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            HStack {
                TabButton(
                    title: "Áttekintés",
                    icon: "house.fill",
                    selected: selectedTab == 0
                ) {
                    selectedTab = 0
                }

                TabButton(
                    title: "Vizsgák",
                    icon: "calendar",
                    selected: selectedTab == 1
                ) {
                    selectedTab = 1
                }

                TabButton(
                    title: "Mai terv",
                    icon: "note.text",
                    selected: selectedTab == 2
                ) {
                    selectedTab = 2
                }

                TabButton(
                    title: "Félév",
                    icon: "chart.bar.fill",
                    selected: selectedTab == 3
                ) {
                    selectedTab = 3
                }

                TabButton(
                    title: "Értesítők",
                    icon: "bell.fill",
                    selected: selectedTab == 4
                ) {
                    selectedTab = 4
                }
            }
            .padding(.vertical, 8)
            .background(Color(.systemBackground))
        }
        .tint(.indigo)
    }
}

struct TabButton: View {
    let title: String
    let icon: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20))

                Text(title)
                    .font(.caption2)
            }
            .foregroundStyle(selected ? .indigo : .secondary)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    let container = try! ModelContainer(
        for: Exam.self,
        DailyNote.self,
        configurations: .init(isStoredInMemoryOnly: true)
    )

    let ctx = container.mainContext

    ctx.insert(
        Exam(
            subject: "Matematika",
            date: .now.addingTimeInterval(86400 * 2),
            priority: .high
        )
    )

    ctx.insert(
        Exam(
            subject: "Fizika",
            date: .now.addingTimeInterval(86400 * 5),
            priority: .high
        )
    )

    ctx.insert(
        Exam(
            subject: "Történelem",
            date: .now.addingTimeInterval(86400 * 10),
            priority: .medium
        )
    )

    ctx.insert(
        Exam(
            subject: "Kémia",
            date: .now.addingTimeInterval(86400 * 14),
            priority: .medium
        )
    )

    ctx.insert(
        Exam(
            subject: "Testnevelés",
            date: .now.addingTimeInterval(86400 * 20),
            priority: .low
        )
    )

    let completed = Exam(
        subject: "Irodalom",
        date: .now.addingTimeInterval(-86400 * 3),
        priority: .medium
    )

    completed.isCompleted = true
    ctx.insert(completed)

    return ContentView()
        .modelContainer(container)
}
