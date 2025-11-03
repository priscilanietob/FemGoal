import SwiftUI

// MARK: - MODELOS

struct ActivityEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var date: Date
    var type: String
    var durationMinutes: Int
    var intensity: String
    var notes: String
    var completed: Bool
}

struct Workout: Identifiable {
    var id = UUID()
    var name: String
    var category: String // Cardio, Pierna, Espalda...
    var difficulty: String // Ligero, Intenso...
    var suitableForInjury: Bool
    var description: String
    var duration: Int
    var pace: String
    var calories: Int
    var elevationGain: Int
    var exercises: [WorkoutExercise]? = nil // <- si es rutina, aquí vienen los ejercicios
}

struct WorkoutExercise: Identifiable, Codable {
    var id = UUID()
    var name: String
    var description: String
    var duration: Int // minutos
}

// MARK: - MAIN VIEW

struct ActivityDiaryView: View {
    @AppStorage("activity_entries") private var rawEntries: String = ""
    @AppStorage("activity_onboarding_seen") private var onboardingSeen: Bool = false

    @State private var entries: [ActivityEntry] = []
    @State private var showAdd: Bool = false
    @State private var selectedWorkout: Workout? = nil
    @State private var showSession: Bool = false

    var body: some View {
        Group {
            if onboardingSeen {
                mainContent
            } else {
                onboardingView
            }
        }
        // vista detalle ejercicio
        .sheet(item: $selectedWorkout) { workout in
            DetalleEjercicioView(ejercicio: workout) { iniciarSesion(workout) }
        }
        // vista sesión en ejecución
        .sheet(isPresented: $showSession) {
            if let rutina = selectedWorkout {
                WorkoutSessionView(rutina: rutina) { nuevaEntrada in
                    entries.append(nuevaEntrada)
                    save(entries)
                    showSession = false
                }
            }
        }
        .onAppear {
            if onboardingSeen {
                entries = load()
            }
        }
    }

    // MARK: - ONBOARDING
    private var onboardingView: some View {
        VStack(spacing: 24) {
            Spacer()
            Image("fitness_women")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 250)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(radius: 4)

            Text("Activity")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.fgPrimary)

            Text("Aquí podrás registrar tus actividades, descubrir rutinas populares o crear tu propio plan personalizado.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundColor(.fgTextSecondary)
                .padding(.horizontal, 24)

            Spacer()

            Button(action: {
                withAnimation {
                    onboardingSeen = true
                    entries = load()
                }
            }) {
                Text("Comenzar")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                    .background(Color.fgAccent)
                    .cornerRadius(12)
                    .padding(.horizontal, 40)
            }

            Spacer()
        }
        .background(Color.fgBackground.ignoresSafeArea())
    }

    // MARK: - MAIN CONTENT
    private var mainContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                // POPULAR WORKOUTS
                Text("Rutinas Populares")
                    .font(.headline)
                    .foregroundColor(.fgPrimary)
                    .padding(.horizontal)

                LazyVStack(spacing: 12) {
                    ForEach(popularWorkouts) { workout in
                        WorkoutCardView(workout: workout)
                            .onTapGesture { selectedWorkout = workout }
                    }
                }
                .padding(.horizontal)

                Divider().padding(.vertical)

                // PLAN PERSONALIZADO
                Text("Plan Personalizado")
                    .font(.headline)
                    .foregroundColor(.fgPrimary)
                    .padding(.horizontal)

                LazyVStack(spacing: 12) {
                    ForEach(customExercises) { workout in
                        WorkoutCardView(workout: workout)
                            .onTapGesture { selectedWorkout = workout }
                    }
                }
                .padding(.horizontal)

                Divider().padding(.vertical)

                // DIARIO
                Text("Tu Diario")
                    .font(.headline)
                    .foregroundColor(.fgPrimary)
                    .padding(.horizontal)

                if entries.isEmpty {
                    Text("Aún no registras actividades.")
                        .font(.caption)
                        .foregroundColor(.fgTextSecondary)
                        .padding(.horizontal)
                } else {
                    ForEach(entries.sorted(by: { $0.date > $1.date })) { entry in
                        ActivityCardView(
                            entrada: entry,
                            alAlternarCompletado: { toggleCompleted(entry) },
                            alEliminar: { delete(entry) }
                        )
                    }
                    .padding(.horizontal)
                }

                Button(action: { showAdd = true }) {
                    Label("Agregar actividad", systemImage: "plus.circle.fill")
                        .font(.subheadline)
                        .foregroundColor(.fgPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
                        )
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .sheet(isPresented: $showAdd) {
            AddActivityView { newEntry in
                entries.append(newEntry)
                save(entries)
            }
        }
    }

    // MARK: - FUNCIONES
    private func iniciarSesion(_ workout: Workout) {
        selectedWorkout = workout
        showSession = true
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
        if let data = try? JSONEncoder().encode(e),
           let json = String(data: data, encoding: .utf8) {
            rawEntries = json
        }
    }

    // MARK: - DATOS DE MUESTRA
    private var popularWorkouts: [Workout] {
        [
            Workout(
                name: "Full Body Burn",
                category: "Cardio",
                difficulty: "Intenso",
                suitableForInjury: false,
                description: "Rutina de cuerpo completo enfocada en resistencia y fuerza.",
                duration: 30,
                pace: "7:30 min/km",
                calories: 280,
                elevationGain: 10,
                exercises: [
                    WorkoutExercise(name: "Jumping Jacks", description: "Calentamiento", duration: 3),
                    WorkoutExercise(name: "Sentadillas", description: "Fuerza inferior", duration: 5),
                    WorkoutExercise(name: "Plancha", description: "Core", duration: 2),
                    WorkoutExercise(name: "Burpees", description: "Alta intensidad", duration: 4)
                ]
            ),
            Workout(
                name: "Lower Body Sculpt",
                category: "Pierna",
                difficulty: "Media",
                suitableForInjury: true,
                description: "Ejercicios de pierna enfocados en tonificar sin alto impacto.",
                duration: 25,
                pace: "—",
                calories: 210,
                elevationGain: 5,
                exercises: [
                    WorkoutExercise(name: "Desplantes", description: "Piernas y glúteos", duration: 5),
                    WorkoutExercise(name: "Puente de glúteo", description: "Core inferior", duration: 3),
                    WorkoutExercise(name: "Elevaciones de talones", description: "Pantorrillas", duration: 2)
                ]
            )
        ]
    }

    private var customExercises: [Workout] {
        [
            Workout(name: "Push Ups", category: "Fuerza", difficulty: "Intenso", suitableForInjury: false,
                    description: "Ejercicio clásico para pecho y brazos. Mantén la espalda recta.",
                    duration: 10, pace: "—", calories: 50, elevationGain: 0),
            Workout(name: "Knee Push Ups", category: "Fuerza", difficulty: "Ligero", suitableForInjury: true,
                    description: "Versión modificada de push ups ideal si tienes lesión o comienzas.",
                    duration: 8, pace: "—", calories: 40, elevationGain: 0),
            Workout(name: "Sit Ups", category: "Abdomen", difficulty: "Media", suitableForInjury: false,
                    description: "Fortalece el core y mejora la postura con repeticiones controladas.",
                    duration: 12, pace: "—", calories: 60, elevationGain: 0)
        ]
    }
}

// MARK: - DETALLE DEL EJERCICIO

struct DetalleEjercicioView: View {
    let ejercicio: Workout
    var onStart: () -> Void
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(ejercicio.name)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.fgPrimary)

                    Text(ejercicio.description)
                        .font(.body)
                        .foregroundColor(.fgTextSecondary)

                    VStack(spacing: 12) {
                        filaInfo(titulo: "Duración estimada", valor: "\(ejercicio.duration) min")
                        filaInfo(titulo: "Ritmo promedio", valor: ejercicio.pace)
                        filaInfo(titulo: "Calorías aproximadas", valor: "\(ejercicio.calories) kcal")
                        filaInfo(titulo: "Ganancia de elevación", valor: "\(ejercicio.elevationGain) m")
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
                    )

                    Spacer()

                    Button(action: {
                        onStart()
                    }) {
                        Text("Comenzar")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity)
                            .background(Color.fgAccent)
                            .cornerRadius(12)
                    }
                }
                .padding()
            }
            .navigationTitle(ejercicio.category)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cerrar") { cerrar() }
                }
            }
        }
    }

    private func filaInfo(titulo: String, valor: String) -> some View {
        HStack {
            Text(titulo)
                .font(.caption)
                .foregroundColor(.fgTextSecondary)
            Spacer()
            Text(valor)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.fgPrimary)
        }
    }
}

// MARK: - SESIÓN ACTIVA DE EJERCICIO

struct WorkoutSessionView: View {
    let rutina: Workout
    var alFinalizar: (ActivityEntry) -> Void

    @Environment(\.dismiss) private var cerrar
    @State private var indiceActual = 0
    @State private var tiempo = 0
    @State private var temporizadorActivo = false
    @State private var timer: Timer?

    var body: some View {
        VStack(spacing: 20) {
            Text(rutina.name)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.fgPrimary)

            // Progreso
            ProgressView(value: progreso)
                .tint(.fgAccent)
                .scaleEffect(x: 1, y: 1.8, anchor: .center)
                .padding(.horizontal)
            Text("\(Int(progreso * 100))% completado")
                .font(.caption)
                .foregroundColor(.fgTextSecondary)

            if let ejercicios = rutina.exercises, indiceActual < ejercicios.count {
                let ejercicio = ejercicios[indiceActual]
                VStack(spacing: 8) {
                    Text(ejercicio.name)
                        .font(.headline)
                        .foregroundColor(.fgPrimary)
                    Text(ejercicio.description)
                        .font(.caption)
                        .foregroundColor(.fgTextSecondary)
                    Text("Duración estimada: \(ejercicio.duration) min")
                        .font(.caption2)
                        .foregroundColor(.fgTextSecondary)
                }
                .padding()
                .background(Color.white)
                .cornerRadius(12)
                .shadow(radius: 1)
            }

            // Cronómetro
            VStack {
                Text(formatearTiempo(tiempo))
                    .font(.system(size: 40, weight: .bold, design: .monospaced))
                    .foregroundColor(.fgPrimary)
                Button(temporizadorActivo ? "Pausar" : "Iniciar") {
                    if temporizadorActivo { detenerTimer() } else { iniciarTimer() }
                }
                .padding(.horizontal, 40)
                .padding(.vertical, 10)
                .background(Color.fgAccent)
                .foregroundColor(.white)
                .cornerRadius(10)
            }

            Spacer()

            Button(action: siguienteEjercicio) {
                Text(indiceActual == (rutina.exercises?.count ?? 1) - 1 ? "Finalizar rutina" : "Siguiente ejercicio")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                    .background(Color.fgAccent)
                    .cornerRadius(12)
            }
            .padding(.bottom)
        }
        .padding()
        .onDisappear { detenerTimer() }
    }

    private var progreso: Double {
        guard let ejercicios = rutina.exercises else { return 1.0 }
        return Double(indiceActual) / Double(max(ejercicios.count, 1))
    }

    private func iniciarTimer() {
        temporizadorActivo = true
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            tiempo += 1
        }
    }

    private func detenerTimer() {
        temporizadorActivo = false
        timer?.invalidate()
        timer = nil
    }

    private func siguienteEjercicio() {
        detenerTimer()
        if let ejercicios = rutina.exercises, indiceActual < ejercicios.count - 1 {
            indiceActual += 1
            tiempo = 0
        } else {
            guardarActividad()
        }
    }

    private func guardarActividad() {
        let minutos = tiempo / 60
        let nuevaEntrada = ActivityEntry(
            date: Date(),
            type: rutina.category,
            durationMinutes: minutos,
            intensity: rutina.difficulty,
            notes: "Completaste: \(rutina.name)",
            completed: true
        )
        alFinalizar(nuevaEntrada)
        cerrar()
    }

    private func formatearTiempo(_ segundos: Int) -> String {
        let min = segundos / 60
        let seg = segundos % 60
        return String(format: "%02d:%02d", min, seg)
    }
}
