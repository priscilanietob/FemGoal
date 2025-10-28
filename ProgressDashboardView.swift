import SwiftUI
import Charts

struct ProgressDashboardView: View {
    @ObservedObject var healthKitManager: HealthKitManager
    @AppStorage("activity_entries") private var rawEntries: String = ""
    @AppStorage("day_foodCalories") private var dayFoodCalories: Int = 0
    @AppStorage("hasInjury") private var hasInjury: Bool = false
    @AppStorage("injuryStage") private var injuryStage: String = ""

    private let goalCalories: Int = 1340

    struct CategoryMetric: Identifiable {
        let id = UUID()
        let name: String
        let value: Double
        let color: Color
    }

    struct DailyMinutes: Identifiable {
        let id = UUID()
        let date: Date
        let minutes: Double
    }

    private var biometricsBars: [CategoryMetric] {
        [
            CategoryMetric(name: "Ciclo", value: clamp01(healthKitManager.menstrualPhase) * 100, color: .fgCycle),
            CategoryMetric(name: "Energía", value: clamp01(healthKitManager.energyLevel) * 100, color: .fgEnergy),
            CategoryMetric(name: "Densidad", value: clamp01(healthKitManager.boneDensity) * 100, color: .fgBone)
        ]
    }

    private var caloriesBars: [CategoryMetric] {
        [
            CategoryMetric(name: "Objetivo", value: Double(goalCalories), color: .fgAccent.opacity(0.35)),
            CategoryMetric(name: "Registradas", value: Double(dayFoodCalories), color: .fgAccent)
        ]
    }

    private var weeklyMinutes: [DailyMinutes] {
        let entries = loadEntries()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<7).map { offset in
            let day = calendar.date(byAdding: .day, value: -offset, to: today)!
            let total = entries
                .filter { calendar.isDate($0.date, inSameDayAs: day) }
                .reduce(0) { $0 + Double($1.durationMinutes) }
            return DailyMinutes(date: day, minutes: total)
        }.reversed()
    }

    private var completedThisWeek: Int {
        let cal = Calendar.current
        let now = Date()
        let start = cal.date(byAdding: .day, value: -6, to: cal.startOfDay(for: now))!
        return loadEntries().filter { e in
            e.completed && e.date >= start
        }.count
    }

    private var totalMinutesThisWeek: Int {
        weeklyMinutes.reduce(0) { $0 + Int($1.minutes) }
    }

    private var averageIntensityThisWeek: String {
        let cal = Calendar.current
        let now = Date()
        let start = cal.date(byAdding: .day, value: -6, to: cal.startOfDay(for: now))!
        let weekEntries = loadEntries().filter { $0.date >= start }
        guard !weekEntries.isEmpty else { return "—" }
        let map: [String:Int] = ["Baja":1, "Media":2, "Alta":3]
        let avg = Double(weekEntries.reduce(0) { $0 + (map[$1.intensity] ?? 2) }) / Double(weekEntries.count)
        switch avg {
        case ..<1.5: return "Baja"
        case ..<2.5: return "Media"
        default: return "Alta"
        }
    }

    // MARK: - Riesgo de lesión
    private var intensityNumericAvg: Double {
        let cal = Calendar.current
        let now = Date()
        let start = cal.date(byAdding: .day, value: -6, to: cal.startOfDay(for: now))!
        let weekEntries = loadEntries().filter { $0.date >= start }
        guard !weekEntries.isEmpty else { return 0 }
        let map: [String:Int] = ["Baja":1, "Media":2, "Alta":3]
        let avg = Double(weekEntries.reduce(0) { $0 + (map[$1.intensity] ?? 2) }) / Double(weekEntries.count)
        return avg
    }

    private var trainingRiskContribution: Double {
        // Normaliza carga por minutos (hasta ~300) y pondera por intensidad
        let loadNorm = min(1.0, Double(totalMinutesThisWeek) / 300.0)
        let intensityNorm = min(1.0, max(0.0, (intensityNumericAvg - 1.0) / 2.0)) // 0..1
        return loadNorm * intensityNorm * 40.0 // hasta 40
    }

    private var injuryBaseContribution: Double {
        guard hasInjury else { return 0 }
        let s = injuryStage.lowercased()
        if s.contains("grave") || s.contains("aguda") { return 30 }
        if s.contains("moderada") || s.contains("subaguda") { return 20 }
        if s.contains("leve") || s.contains("rehabil") { return 10 }
        return 15 // desconocido
    }

    private var energyRiskContribution: Double {
        let energy = clamp01(healthKitManager.energyLevel)
        return (1.0 - energy) * 30.0
    }

    private var boneRiskContribution: Double {
        let bone = clamp01(healthKitManager.boneDensity)
        return (1.0 - bone) * 20.0
    }

    private var riskScore: Double {
        min(100.0, injuryBaseContribution + trainingRiskContribution + energyRiskContribution + boneRiskContribution)
    }

    private var riskLevel: String {
        let s = riskScore
        if s < 33 { return "Bajo" }
        if s < 66 { return "Medio" }
        return "Alto"
    }

    private var riskBars: [CategoryMetric] {
        [
            CategoryMetric(name: "Lesión", value: injuryBaseContribution, color: .fgAccent),
            CategoryMetric(name: "Carga", value: trainingRiskContribution, color: .fgAccent.opacity(0.7)),
            CategoryMetric(name: "Energía", value: energyRiskContribution, color: .fgEnergy),
            CategoryMetric(name: "Densidad", value: boneRiskContribution, color: .fgBone)
        ]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Encabezado
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Estado de salud")
                            .font(.headline)
                            .foregroundColor(.fgPrimary)
                        Text("Fase: \(phaseNameFor(healthKitManager.menstrualPhase)) · Energía: \(Int(clamp01(healthKitManager.energyLevel)*100))% · Densidad: \(Int(clamp01(healthKitManager.boneDensity)*100))%")
                            .font(.caption)
                            .foregroundColor(.fgTextSecondary)
                    }
                    Spacer()
                }

                // Gráfica biométrica (ciclo, energía, densidad)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "chart.bar.xaxis")
                            .foregroundColor(.fgAccent)
                        Text("Biométricas actuales")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.fgPrimary)
                        Spacer()
                    }
                    Chart(biometricsBars) { m in
                        BarMark(
                            x: .value("Métrica", m.name),
                            y: .value("Valor", m.value)
                        )
                        .foregroundStyle(m.color)
                    }
                    .frame(height: 160)
                }
                .padding()
                .background(Color.white)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
                )

                // Actividad semanal (minutos por día)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "figure.run")
                            .foregroundColor(.fgAccent)
                        Text("Actividad semanal")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.fgPrimary)
                        Spacer()
                    }
                    Chart(weeklyMinutes) { d in
                        BarMark(
                            x: .value("Día", shortDay(d.date)),
                            y: .value("Min", d.minutes)
                        )
                        .foregroundStyle(Color.fgAccent)
                    }
                    .frame(height: 160)
                    HStack(spacing: 12) {
                        metricChip(title: "Completadas", value: "\(completedThisWeek)")
                        metricChip(title: "Min totales", value: "\(totalMinutesThisWeek)")
                        metricChip(title: "Intensidad", value: averageIntensityThisWeek)
                    }
                }
                .padding()
                .background(Color.white)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
                )

                // Riesgo de lesión
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "bandage")
                            .foregroundColor(.fgAccent)
                        Text("Riesgo de lesión")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.fgPrimary)
                        Spacer()
                        Text(riskLevel)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(riskColor(for: riskScore))
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .background(riskColor(for: riskScore).opacity(0.12))
                            .cornerRadius(10)
                    }
                    Chart(riskBars) { m in
                        BarMark(
                            x: .value("Componente", m.name),
                            y: .value("Contribución", m.value)
                        )
                        .foregroundStyle(m.color)
                    }
                    .frame(height: 140)
                    HStack(spacing: 12) {
                        metricChip(title: "Score", value: "\(Int(riskScore))")
                        metricChip(title: "Con lesión", value: hasInjury ? "Sí" : "No")
                        metricChip(title: "Intensidad", value: averageIntensityThisWeek)
                    }
                    Text("Basado en carga semanal, energía y densidad ósea.")
                        .font(.caption)
                        .foregroundColor(.fgTextSecondary)
                }
                .padding()
                .background(Color.white)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
                )

                // Nutrición: Calorías objetivo vs registradas (hoy)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "fork.knife")
                            .foregroundColor(.fgAccent)
                        Text("Calorías hoy")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.fgPrimary)
                        Spacer()
                    }
                    Chart(caloriesBars) { m in
                        BarMark(
                            x: .value("Tipo", m.name),
                            y: .value("Cal", m.value)
                        )
                        .foregroundStyle(m.color)
                    }
                    .frame(height: 140)
                    HStack(spacing: 12) {
                        let restante = max(0, goalCalories - dayFoodCalories)
                        metricChip(title: "Registradas", value: "\(dayFoodCalories)")
                        metricChip(title: "Objetivo", value: "\(goalCalories)")
                        metricChip(title: "Restantes", value: "\(restante)")
                    }
                }
                .padding()
                .background(Color.white)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
                )
            }
            .padding()
            .background(Color.fgBackground.ignoresSafeArea())
        }
    }

    private func clamp01(_ v: Double) -> Double { max(0, min(1, v)) }

    private func riskColor(for score: Double) -> Color {
        if score < 33 { return .green }
        if score < 66 { return .orange }
        return .red
    }

    private func loadEntries() -> [ActivityEntry] {
        guard !rawEntries.isEmpty, let data = rawEntries.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([ActivityEntry].self, from: data)) ?? []
    }

    private func shortDay(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_MX")
        f.setLocalizedDateFormatFromTemplate("EEE")
        return f.string(from: date)
    }

    private func metricChip(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.fgTextSecondary)
            Text(value)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.fgPrimary)
        }
        .padding(10)
        .background(Color.white)
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
        )
    }
}