import SwiftUI

struct ActivityEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var date: Date
    var type: String
    var durationMinutes: Int
    var intensity: String
    var notes: String
    var completed: Bool
}

struct ActivityDiaryView: View {
    @AppStorage("activity_entries") private var rawEntries: String = ""
    @AppStorage("staff_activity_update") private var staffUpdate: String = ""

    @State private var entries: [ActivityEntry] = []
    @State private var showAdd: Bool = false
    @State private var showStaffUpdate: Bool = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Banner de actualización del staff
                if !staffUpdate.isEmpty {
                    HStack(alignment: .center, spacing: 10) {
                        Image(systemName: "megaphone.fill")
                            .foregroundColor(.fgAccent)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Actualización de actividad")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.fgPrimary)
                            Text("El staff actualizó tu plan. Consulta los detalles.")
                                .font(.caption)
                                .foregroundColor(.fgTextSecondary)
                        }
                        Spacer()
                        Button(action: { showStaffUpdate = true }) {
                            Text("Ver")
                                .font(.caption)
                                .foregroundColor(.white)
                                .padding(.vertical, 6)
                                .padding(.horizontal, 10)
                                .background(Color.fgAccent)
                                .cornerRadius(10)
                        }
                    }
                    .padding(12)
                    .background(Color.white)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
                    )
                }

                // Botón para agregar actividad
                Button(action: { showAdd = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(.fgAccent)
                        Text("Agregar actividad")
                            .font(.subheadline)
                            .foregroundColor(.fgPrimary)
                        Spacer()
                    }
                    .padding(12)
                    .background(Color.white)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
                    )
                }

                // Lista de actividades
                if entries.isEmpty {
                    Text("Aún no registras actividades.")
                        .font(.caption)
                        .foregroundColor(.fgTextSecondary)
                        .padding(.top, 8)
                } else {
                    ForEach(entries.sorted(by: { $0.date > $1.date })) { entry in
                        ActivityCardView(entry: entry,
                                         onToggleCompleted: { toggleCompleted(entry) },
                                         onDelete: { delete(entry) })
                    }
                }
            }
            .padding()
            .background(Color.fgBackground.ignoresSafeArea())
        }
        .onAppear { entries = load() }
        .sheet(isPresented: $showAdd) {
            AddActivityView { newEntry in
                entries.append(newEntry)
                save(entries)
            }
        }
        .sheet(isPresented: $showStaffUpdate) {
            NavigationView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Actualización del staff")
                        .font(.headline)
                        .foregroundColor(.fgPrimary)
                    Text(staffUpdate)
                        .font(.caption)
                        .foregroundColor(.fgTextSecondary)
                    Spacer()
                    Button(action: { staffUpdate = ""; showStaffUpdate = false }) {
                        Text("Marcar como visto")
                            .foregroundColor(.white)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity)
                            .background(Color.fgAccent)
                            .cornerRadius(12)
                    }
                }
                .padding()
                .navigationTitle("Staff")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    private func toggleCompleted(_ entry: ActivityEntry) {
        guard let idx = entries.firstIndex(of: entry) else { return }
        entries[idx].completed.toggle()
        save(entries)
    }

    private func delete(_ entry: ActivityEntry) {
        entries.removeAll { $0.id == entry.id }
        save(entries)
    }

    private func load() -> [ActivityEntry] {
        guard !rawEntries.isEmpty, let data = rawEntries.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([ActivityEntry].self, from: data)) ?? []
    }

    private func save(_ e: [ActivityEntry]) {
        if let data = try? JSONEncoder().encode(e), let json = String(data: data, encoding: .utf8) {
            rawEntries = json
        }
    }
}

struct ActivityCardView: View {
    let entry: ActivityEntry
    let onToggleCompleted: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: iconName(for: entry.type))
                    .foregroundColor(.fgAccent)
                Text(entry.type)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.fgPrimary)
                Spacer()
                Button(action: onToggleCompleted) {
                    HStack(spacing: 6) {
                        Image(systemName: entry.completed ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(entry.completed ? .fgAccent : .fgAccent.opacity(0.6))
                        Text(entry.completed ? "Completada" : "Pendiente")
                            .font(.caption)
                            .foregroundColor(.fgPrimary)
                    }
                }
            }
            Text("Duración: \(entry.durationMinutes) min · Intensidad: \(entry.intensity)")
                .font(.caption)
                .foregroundColor(.fgTextSecondary)
            Text(formattedDate(entry.date))
                .font(.caption2)
                .foregroundColor(.fgTextSecondary)
            if !entry.notes.isEmpty {
                Text(entry.notes)
                    .font(.caption)
                    .foregroundColor(.fgPrimary)
            }
            HStack {
                Spacer()
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundColor(.fgAccent)
                }
            }
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
        )
    }

    private func iconName(for type: String) -> String {
        switch type.lowercased() {
        case "fuerza": return "dumbbell"
        case "cardio": return "heart.fill"
        case "movilidad": return "figure.yoga"
        default: return "figure.run"
        }
    }

    private func formattedDate(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_MX")
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: d)
    }
}

struct AddActivityView: View {
    var onSave: (ActivityEntry) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var type: String = "Fuerza"
    @State private var durationMinutes: Int = 45
    @State private var intensity: String = "Media"
    @State private var date: Date = Date()
    @State private var notes: String = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Tipo")) {
                    Picker("Tipo", selection: $type) {
                        ForEach(["Fuerza","Cardio","Movilidad","Otro"], id: \.self) { t in
                            Text(t).tag(t)
                        }
                    }
                }
                Section(header: Text("Duración")) {
                    Stepper(value: $durationMinutes, in: 5...240, step: 5) {
                        Text("\(durationMinutes) minutos")
                    }
                }
                Section(header: Text("Intensidad")) {
                    Picker("Intensidad", selection: $intensity) {
                        ForEach(["Baja","Media","Alta"], id: \.self) { i in
                            Text(i).tag(i)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section(header: Text("Fecha")) {
                    DatePicker("", selection: $date, displayedComponents: [.date, .hourAndMinute])
                        .labelsHidden()
                }
                Section(header: Text("Notas")) {
                    TextField("Opcional", text: $notes)
                }
            }
            .navigationTitle("Agregar actividad")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("Cerrar") { dismiss() } }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Guardar") {
                        let entry = ActivityEntry(date: date, type: type, durationMinutes: durationMinutes, intensity: intensity, notes: notes, completed: false)
                        onSave(entry)
                        dismiss()
                    }
                }
            }
        }
    }
}