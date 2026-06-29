import Foundation

struct TaskItem: Identifiable, Hashable, Codable {
    var id = UUID()
    var title: String
    var isCompleted = false
}

struct TaskGroup: Identifiable, Hashable, Codable {
    var id = UUID()
    var title: String
    var symbolName: String
    var tasks: [TaskItem]
}

extension TaskGroup {
    static let sampleData: [TaskGroup] = [
        TaskGroup(
            title: "School",
            symbolName: "book.fill",
            tasks: [
                TaskItem(title: "Review iPadOS multitasking", isCompleted: true),
                TaskItem(title: "Test Apple Pencil drawing"),
                TaskItem(title: "Export final report")
            ]
        ),
        TaskGroup(
            title: "Home",
            symbolName: "house.fill",
            tasks: [
                TaskItem(title: "Sketch weekend plan"),
                TaskItem(title: "Organize reminders")
            ]
        )
    ]
}
