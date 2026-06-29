import PencilKit
import SwiftUI

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase

    @State private var taskGroups = TaskGroup.sampleData
    @State private var selectedGroupID: TaskGroup.ID? = TaskGroup.sampleData.first?.id
    @State private var columnVisibility: NavigationSplitViewVisibility = .automatic
    @State private var isShowingNewGroup = false
    @State private var canvasView = PKCanvasView()
    @State private var toolPicker = PKToolPicker()

    private let saveKey = "finalComprehensiveAppTaskGroups"

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            List(selection: $selectedGroupID) {
                ForEach(taskGroups) { group in
                    NavigationLink(value: group.id) {
                        Label(group.title, systemImage: group.symbolName)
                    }
                }
            }
            .navigationTitle("Final App")
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(
                min: 220,
                ideal: horizontalSizeClass == .regular ? 300 : 240,
                max: 360
            )
            .toolbar {
                Button {
                    isShowingNewGroup = true
                } label: {
                    Label("Add Group", systemImage: "plus")
                }
                .keyboardShortcut("n", modifiers: .command)
            }
        } detail: {
            if let selectedGroupID,
               let index = taskGroups.firstIndex(where: { $0.id == selectedGroupID }) {
                WorkspaceDetailView(
                    group: $taskGroups[index],
                    canvasView: $canvasView,
                    toolPicker: $toolPicker
                )
            } else {
                ContentUnavailableView("Select a Group", systemImage: "sidebar.left")
            }
        }
        .navigationSplitViewStyle(.balanced)
        .tint(.blue)
        .sheet(isPresented: $isShowingNewGroup) {
            NewGroupView { group in
                taskGroups.append(group)
                selectedGroupID = group.id
            }
        }
        .onAppear(perform: loadData)
        .onChange(of: scenePhase) { _, newValue in
            if newValue == .inactive || newValue == .background {
                saveData()
            }
        }
    }

    private func saveData() {
        if let encodedData = try? JSONEncoder().encode(taskGroups) {
            UserDefaults.standard.set(encodedData, forKey: saveKey)
        }
    }

    private func loadData() {
        guard
            let savedData = UserDefaults.standard.data(forKey: saveKey),
            let decodedGroups = try? JSONDecoder().decode([TaskGroup].self, from: savedData),
            !decodedGroups.isEmpty
        else {
            selectedGroupID = taskGroups.first?.id
            return
        }

        taskGroups = decodedGroups
        selectedGroupID = decodedGroups.first?.id
    }
}

private struct WorkspaceDetailView: View {
    @Binding var group: TaskGroup
    @Binding var canvasView: PKCanvasView
    @Binding var toolPicker: PKToolPicker

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var completedCount: Int {
        group.tasks.filter(\.isCompleted).count
    }

    private var progress: Double {
        group.tasks.isEmpty ? 0 : Double(completedCount) / Double(group.tasks.count)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                taskSection
                drawingSection
            }
            .padding(.horizontal, horizontalSizeClass == .regular ? 28 : 16)
            .padding(.vertical, 24)
            .frame(maxWidth: horizontalSizeClass == .regular ? 840 : .infinity, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .background(Color(.secondarySystemBackground))
        .navigationTitle(group.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(action: addTask) {
                    Label("Add Task", systemImage: "plus")
                }
                .keyboardShortcut("t", modifiers: .command)

                Button(action: clearCanvas) {
                    Label("Clear", systemImage: "trash")
                }
                .keyboardShortcut("k", modifiers: .command)

                Button(action: undo) {
                    Label("Undo", systemImage: "arrow.uturn.backward")
                }
                .keyboardShortcut("z", modifiers: .command)

                Button(action: redo) {
                    Label("Redo", systemImage: "arrow.uturn.forward")
                }
                .keyboardShortcut("r", modifiers: .command)
            }
        }
        .onAppear(perform: setupToolPicker)
    }

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) {
                titleBlock
                Spacer()
                ProgressBadge(progress: progress, completed: completedCount, total: group.tasks.count)
            }

            VStack(alignment: .leading, spacing: 12) {
                titleBlock
                ProgressBadge(progress: progress, completed: completedCount, total: group.tasks.count)
            }
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(group.title, systemImage: group.symbolName)
                .font(.largeTitle.bold())
            Text("Manage tasks, sketch notes, and annotate ideas in one iPad workspace.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var taskSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tasks")
                .font(.headline)

            VStack(spacing: 0) {
                if group.tasks.isEmpty {
                    ContentUnavailableView("No Tasks", systemImage: "checklist")
                        .frame(minHeight: 140)
                } else {
                    ForEach(group.tasks.indices, id: \.self) { index in
                        TaskRow(task: $group.tasks[index])

                        if index < group.tasks.count - 1 {
                            Divider()
                                .padding(.leading, 36)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var drawingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Apple Pencil Notes")
                .font(.headline)

            DrawingCanvasView(canvasView: $canvasView)
                .frame(minHeight: horizontalSizeClass == .regular ? 460 : 360)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color(.separator), lineWidth: 1)
                }
        }
    }

    private func setupToolPicker() {
        toolPicker.setVisible(true, forFirstResponder: canvasView)
        toolPicker.addObserver(canvasView)
        canvasView.becomeFirstResponder()
    }

    private func addTask() {
        withAnimation {
            group.tasks.append(TaskItem(title: "New Task"))
        }
    }

    private func clearCanvas() {
        canvasView.drawing = PKDrawing()
    }

    private func undo() {
        canvasView.undoManager?.undo()
    }

    private func redo() {
        canvasView.undoManager?.redo()
    }
}

private struct ProgressBadge: View {
    let progress: Double
    let completed: Int
    let total: Int

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color.blue.opacity(0.16), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Color.blue, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int((progress * 100).rounded()))%")
                    .font(.caption.bold())
            }
            .frame(width: 54, height: 54)

            VStack(alignment: .leading, spacing: 2) {
                Text("Progress")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(completed) / \(total) complete")
                    .font(.headline)
            }
        }
        .padding(12)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct TaskRow: View {
    @Binding var task: TaskItem

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation {
                    task.isCompleted.toggle()
                }
            } label: {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(task.isCompleted ? .blue : .secondary)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(task.isCompleted ? "Mark incomplete" : "Mark complete")

            TextField("Task Title", text: $task.title)
                .textFieldStyle(.plain)
                .strikethrough(task.isCompleted)
                .foregroundStyle(task.isCompleted ? .secondary : .primary)
        }
        .frame(minHeight: 48)
    }
}

private struct NewGroupView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var groupName = ""
    @State private var selectedIcon = "folder.fill"

    let onSave: (TaskGroup) -> Void

    private let icons = [
        "folder.fill",
        "book.fill",
        "house.fill",
        "pencil.tip",
        "star.fill",
        "checklist"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Group Name") {
                    TextField("E.g. School, Work, Home", text: $groupName)
                }

                Section("Icon") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 48))], spacing: 10) {
                        ForEach(icons, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.title3)
                                    .frame(width: 44, height: 44)
                                    .background(selectedIcon == icon ? Color.blue.opacity(0.16) : Color.clear)
                                    .foregroundStyle(selectedIcon == icon ? .blue : .secondary)
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(selectedIcon == icon ? "Selected icon" : "Select icon")
                        }
                    }
                }
            }
            .navigationTitle("New Group")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let title = groupName.trimmingCharacters(in: .whitespacesAndNewlines)
                        onSave(TaskGroup(title: title, symbolName: selectedIcon, tasks: []))
                        dismiss()
                    }
                    .disabled(groupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
