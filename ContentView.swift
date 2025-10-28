//
//  ContentView.swift
//  Lia
//
//  Created by CETYS Universidad  on 08/10/25.
//

import SwiftUI
import AVFoundation
import HealthKit

// Paleta Femgoal con soporte de hex
extension Color {
    // Inicializador desde HEX (RGB o RGBA)
    init(hex: String) {
        var hexString = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if hexString.hasPrefix("#") { hexString.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: hexString).scanHexInt64(&value)
        let r, g, b, a: Double
        switch hexString.count {
        case 6:
            r = Double((value & 0xFF0000) >> 16) / 255.0
            g = Double((value & 0x00FF00) >> 8) / 255.0
            b = Double(value & 0x0000FF) / 255.0
            a = 1.0
        case 8:
            r = Double((value & 0xFF000000) >> 24) / 255.0
            g = Double((value & 0x00FF0000) >> 16) / 255.0
            b = Double((value & 0x0000FF00) >> 8) / 255.0
            a = Double(value & 0x000000FF) / 255.0
        default:
            r = 1; g = 1; b = 1; a = 1
        }
        self = Color(red: r, green: g, blue: b, opacity: a)
    }

    // Diario obsoleto eliminado
    // Colores de la paleta personalizada
    static let colorBDC997 = Color(hex: "BDC997")
    static let color727D55 = Color(hex: "727D55")
    static let color8F9356 = Color(hex: "8F9356")
    static let color515E4C = Color(hex: "515E4C")
    static let colorE6A9AA = Color(hex: "E6A9AA")
    static let colorD1858D = Color(hex: "D1858D")
    static let colorCD6F81 = Color(hex: "CD6F81")
    static let color6B4D57 = Color(hex: "6B4D57")
    static let color8FC9D0 = Color(hex: "8FC9D0")
    static let colorE0D9CF = Color(hex: "E0D9CF")
    static let color6DA6AB = Color(hex: "6DA6AB")
    static let colorEADFE1 = Color(hex: "EADFE1")
    static let color3A3A3A = Color(hex: "3A3A3A")

    // Mapeo de colores usados en la app
    static let fgPrimary = color3A3A3A
    static let fgAccent = colorD1858D
    static let fgBackground = Color.white
    static let fgCard = Color.white
    static let fgRing = fgAccent
    static let fgRingTrack = colorE0D9CF
    static let fgTextSecondary = Color.color515E4C.opacity(0.7)

    // Colores específicos de métricas
    static let fgCycle = color8F9356
    static let fgBone = colorD1858D
    static let fgEnergy = color6DA6AB
}

// Modelo para las notificaciones
struct AppNotification {
    var id = UUID()
    var title: String
    var description: String
    var type: AppNotificationType
    var supportsVoice: Bool = false
}

enum AppNotificationType {
    case nutrition
    case training
}

// Modelo para las estadísticas
struct AppStatistic {
    var id = UUID()
    var title: String
    var value: String
    var trend: AppTrend
}

enum AppTrend {
    case up
    case down
    case stable
}

// Rol de uso de la app (Jugadora vs Staff)
// Eliminado: UserRole y soporte de staff

func phaseNameFor(_ v: Double) -> String {
    let v = max(0, min(1, v))
    if v < 0.25 { return "Menstruación" }
    else if v < 0.5 { return "Folicular" }
    else if v < 0.75 { return "Ovulación" }
    else { return "Lútea" }
}


// Modelo de pendientes al estilo Reminders
struct AppPendingItem: Identifiable {
    var id = UUID()
    var title: String
    var isDone: Bool = false
}

struct ContentView: View {
    // HealthKit Manager
    @StateObject private var healthKitManager = HealthKitManager()
    @State private var speechSynthesizer = AVSpeechSynthesizer()
    // Eliminado: showStaffProfile
    
    @State private var notifications = [
        AppNotification(title: "Cena pendiente", description: "Olvidaste registrar tu cena. Toca el micrófono.", type: .nutrition, supportsVoice: true),
        AppNotification(title: "Recomendaciones del día", description: "Consulta el banner de tips.", type: .nutrition)
    ]
    @State private var statistics = [
        AppStatistic(title: "Rendimiento", value: "85%", trend: .up),
        AppStatistic(title: "Recuperación", value: "Buena", trend: .stable),
        AppStatistic(title: "Hidratación", value: "Óptima", trend: .up)
    ]
    // Pendientes (Reminders)
    @State private var pendingItems: [AppPendingItem] = [
        AppPendingItem(title: "Completar entrenamiento de hoy"),
        AppPendingItem(title: "Revisar plan de nutrición"),
        AppPendingItem(title: "Registrar hidratación")
    ]
    // Estado para expandir detalles de fase del ciclo
    @State private var showPhaseDetails: Bool = false
    @State private var showTipsExpanded: Bool = false
    // Estado de lesión para personalización de recomendaciones
    @AppStorage("hasInjury") private var hasInjury: Bool = false
    @AppStorage("injuryType") private var injuryType: String = ""
    @AppStorage("injuryStage") private var injuryStage: String = ""
    @AppStorage("injuryStartDate") private var injuryStartDate: String = ""
    // Presentación del chat como hoja/modal
    @State private var showInjurySurvey: Bool = false
    // Control de pestaña seleccionada para habilitar swipe entre tabs
    @State private var selectedTab: Int = 0
    @State private var showAssistantAlert: Bool = false
    @State private var assistantAlertText: String = ""
    @AppStorage("day_foodCalories") private var dayFoodCalories: Int = 0

    // Eliminado: selector de perfil y UserRole

    
    init() { }
// Recomendaciones calculadas dinámicamente por IA (basada en reglas)
    private var aiRecs: (nutrition: [String], exercise: [String], daily: [String]) {
        generateRecommendations(
            cycle: healthKitManager.menstrualPhase,
            energy: healthKitManager.energyLevel,
            boneDensity: healthKitManager.boneDensity,
            hasInjury: hasInjury,
            injuryType: injuryType,
            injuryStage: injuryStage
        )
    }
    
    private func speakDailyTasks() {
        let hour = Calendar.current.component(.hour, from: Date())
        let greeting: String
        if hour >= 5 && hour < 12 { greeting = "Buenos días" }
        else if hour < 19 { greeting = "Buenas tardes" }
        else { greeting = "Buenas noches" }

        var message = "\(greeting). "

        if pendingItems.isEmpty {
            message += "Sin pendientes por ahora. "
        } else {
            message += "Tienes \(pendingItems.count) pendientes. "
        }

        // No leer recomendaciones específicas: pedir "consulta los tips"
        message += "Consulta los tips en el banner. "
        message += "Puedes usar el micrófono para registrar la cena por voz. "

        let utterance = AVSpeechUtterance(string: message)
        utterance.voice = AVSpeechSynthesisVoice(language: "es-MX")
        utterance.rate = 0.45
        speechSynthesizer.speak(utterance)
    }
    
    var body: some View {
        playerTabView
    }

    // MARK: - Extracted subviews to simplify type-checking
    private var metricsRow: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Circle().fill(Color.fgCycle).frame(width: 10, height: 10)
                Text("Periodo: \(Int(max(0, min(1, healthKitManager.menstrualPhase)) * 100))%")
                    .font(.caption)
                    .foregroundColor(.fgPrimary)
            }
            .padding(8)
            .background(Color.white)
            .cornerRadius(12)

            HStack(spacing: 8) {
                Circle().fill(Color.fgBone).frame(width: 10, height: 10)
                Text("Densidad: \(Int(max(0, min(1, healthKitManager.boneDensity)) * 100))%")
                    .font(.caption)
                    .foregroundColor(.fgPrimary)
            }
            .padding(8)
            .background(Color.white)
            .cornerRadius(12)

            HStack(spacing: 8) {
                Circle().fill(Color.fgEnergy).frame(width: 10, height: 10)
                Text("Energía: \(Int(max(0, min(1, healthKitManager.energyLevel)) * 100))%")
                    .font(.caption)
                    .foregroundColor(.fgPrimary)
            }
            .padding(8)
            .background(Color.white)
            .cornerRadius(12)

            Button(action: { showInjurySurvey = true }) {
                HStack(spacing: 6) {
                    Image(systemName: hasInjury ? "bandage.fill" : "bandage")
                        .foregroundColor(.fgAccent)
                    Text(hasInjury ? "Lesión: Sí" : "Lesión: No")
                        .font(.caption)
                        .foregroundColor(.fgPrimary)
                }
                .padding(8)
                .background(Color.white)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
                )
            }
        }
        .padding(.horizontal)
    }

    private var assistantCardsSection: some View { EmptyView() }

    private func simulateVoiceRegisterDinner() {
        dayFoodCalories += 520
        selectedTab = 1
        assistantAlertText = "Listo: agregué pollo con arroz (+520 kcal)."
        showAssistantAlert = true
        print("[Voice] Registro de cena simulado: +520 kcal, total día=\(dayFoodCalories)")
    }

    // MARK: - Tabs
    private var homeTab: some View {
        NavigationView {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 20) {
                    // Eliminado: selector de perfil

                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.fgAccent.opacity(0.08), lineWidth: 1)
                            )
                            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
                        ConcentricRingsView(
                            cycle: healthKitManager.menstrualPhase,
                            energy: healthKitManager.energyLevel,
                            boneDensity: healthKitManager.boneDensity
                        )
                        .padding()
                    }
                    .padding(.horizontal)

                    TipsBannerView(isExpanded: $showTipsExpanded,
                                   nutritionTips: aiRecs.nutrition,
                                   exerciseTips: aiRecs.exercise,
                                   dailyTips: aiRecs.daily)
                        .padding(.horizontal)

                    metricsRow

                    // Asistente interactivo
                    assistantCardsSection

                    EmptyView()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Actualizaciones")
                            .font(.headline)
                            .foregroundColor(.fgPrimary)
                            .padding(.horizontal)
                        ForEach(notifications, id: \.id) { notification in
                            NotificationCardView(notification: notification, onMic: notification.supportsVoice ? { simulateVoiceRegisterDinner() } : nil)
                        }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Pendientes")
                            .font(.headline)
                            .foregroundColor(.fgPrimary)
                            .padding(.horizontal)
                        ForEach(Array(pendingItems.enumerated()), id: \.element.id) { index, _ in
                            PendingItemRow(item: $pendingItems[index])
                        }
                    }

                    CyclePhaseBannerView(phaseValue: healthKitManager.menstrualPhase, isExpanded: $showPhaseDetails)
                }
                .padding(.vertical)
                .padding(.bottom, 100)
                .background(Color.fgBackground.ignoresSafeArea())
            }
            .navigationTitle("FemGoal")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { speakDailyTasks() }
            .sheet(isPresented: $showInjurySurvey) {
                NavigationView {
                    Form {
                        Section(header: Text("Confirmación")) {
                            Picker("¿Tienes lesión?", selection: $hasInjury) {
                                Text("No").tag(false)
                                Text("Sí").tag(true)
                            }
                            .pickerStyle(.segmented)
                        }
                        Section(header: Text("Tipo de lesión")) {
                            Picker("Tipo", selection: $injuryType) {
                                ForEach(["Tobillo","Rodilla","Hombro","Espalda","Muñeca","Otra"], id: \.self) { t in
                                    Text(t).tag(t)
                                }
                            }
                        }
                        Section(header: Text("Gravedad")) {
                            Picker("Gravedad", selection: $injuryStage) {
                                Text("Leve").tag("Leve")
                                Text("Moderada").tag("Moderada")
                                Text("Grave").tag("Grave")
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                    .navigationTitle("Lesiones")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarLeading) { Button("Cerrar") { showInjurySurvey = false } }
                        ToolbarItem(placement: .navigationBarTrailing) { Button("Guardar") { showInjurySurvey = false } }
                    }
                }
            }
            .alert("Asistente", isPresented: $showAssistantAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(assistantAlertText)
            }
        }
    }

    private var diaryTab: some View {
        NavigationView {
            DailyFoodView()
                .background(Color.fgBackground.ignoresSafeArea())
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) { Text("FemGoal").font(.title3).fontWeight(.bold).foregroundColor(.fgPrimary) }
                }
        }
    }

    private var activityTab: some View {
        NavigationView {
            ActivityDiaryView()
                .background(Color.fgBackground.ignoresSafeArea())
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) { Text("FemGoal").font(.title3).fontWeight(.bold).foregroundColor(.fgPrimary) }
                }
        }
    }

    private var progressTab: some View {
        NavigationView {
            ProgressDashboardView(healthKitManager: healthKitManager)
                .background(Color.fgBackground.ignoresSafeArea())
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) { Text("FemGoal").font(.headline).foregroundColor(.fgPrimary) }
                }
        }
    }

    private var playerTabView: some View {
        TabView(selection: $selectedTab) {
            homeTab
                .tag(0)
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Home")
                }
            diaryTab
                .tag(1)
                .tabItem {
                    Image(systemName: "fork.knife")
                    Text("Diary Food")
                }
            activityTab
                .tag(2)
                .tabItem {
                    Image(systemName: "figure.run")
                    Text("Activity")
                }
            progressTab
                .tag(3)
                .tabItem {
                    Image(systemName: "chart.bar.fill")
                    Text("Progress")
                }
        }
        .tint(.fgAccent)
        .contentShape(Rectangle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 20, coordinateSpace: .local)
                .onEnded { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    guard abs(dx) > 40, abs(dx) > abs(dy) * 2 else { return }
                    if dx < 0 {
                        selectedTab = min(selectedTab + 1, 3)
                    } else {
                        selectedTab = max(selectedTab - 1, 0)
                    }
                }
        )
        .tint(.fgAccent)
        // Eliminado: sheet de StaffProfileView
    }
    
// Vista para los círculos de métricas
// REMOVED: MetricCircleView ya no se utiliza en el nuevo diseño.

// Vista para las tarjetas de notificación
struct NotificationCardView: View {
    var notification: AppNotification
    var onMic: (() -> Void)? = nil
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: notification.type == .nutrition ? "fork.knife" : "figure.run")
                .font(.title2)
                .foregroundColor(notification.type == .nutrition ? .fgAccent : .fgPrimary)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(notification.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.fgPrimary)
                
                Text(notification.description)
                    .font(.caption)
                    .foregroundColor(.fgTextSecondary)
            }
            
            Spacer()

            if let onMic = onMic {
                Button(action: onMic) {
                    Image(systemName: "mic.fill")
                        .foregroundColor(.white)
                        .padding(8)
                        .background(Color.fgAccent)
                        .cornerRadius(8)
                }
                .accessibilityLabel("Registrar por voz")
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
        )
        .padding(.horizontal)
    }
}

// Vista para las tarjetas de estadísticas
struct StatisticCardView: View {
    var statistic: AppStatistic

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text(statistic.title)
                    .font(.caption)
                    .foregroundColor(.fgTextSecondary)

                Spacer()

                Image(systemName: trendIcon)
                    .foregroundColor(trendColor)
                    .font(.caption)
            }

            Text(statistic.value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(.fgPrimary)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
        )
    }

    var trendIcon: String {
        switch statistic.trend {
        case .up:
            return "arrow.up.right"
        case .down:
            return "arrow.down.right"
        case .stable:
            return "arrow.right"
        }
    }

    var trendColor: Color {
        switch statistic.trend {
        case .up:
            return .green
        case .down:
            return .red
        case .stable:
            return .fgPrimary
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}


// Vista de anillos concéntricos
struct ConcentricRingsView: View {
    var cycle: Double
    var energy: Double
    var boneDensity: Double
    
    // Estados animados para los anillos
    @State private var animatedCycle: Double = 0
    @State private var animatedEnergy: Double = 0
    @State private var animatedBone: Double = 0
    // Estados para giro inicial
    @State private var spinAngle: Double = 0
    var body: some View {
        ZStack {
            // Tracks suaves por cada anillo para recuperar el estilo multicolor
            Circle()
                .stroke(Color.fgCycle.opacity(0.18), style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .frame(width: 220, height: 220)
                .rotationEffect(.degrees(spinAngle))
            Circle()
                .stroke(Color.fgEnergy.opacity(0.18), style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .frame(width: 180, height: 180)
                .rotationEffect(.degrees(spinAngle))
            Circle()
                .stroke(Color.fgBone.opacity(0.18), style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .frame(width: 140, height: 140)
                .rotationEffect(.degrees(spinAngle))
            // Ciclo (externo)
            Circle()
                .trim(from: 0, to: max(0, min(1, animatedCycle)))
                .stroke(Color.fgCycle, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .frame(width: 220, height: 220)
                .rotationEffect(.degrees(-90))
                .rotationEffect(.degrees(spinAngle))
            // Energía (medio)
            Circle()
                .trim(from: 0, to: max(0, min(1, animatedEnergy)))
                .stroke(Color.fgEnergy, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .frame(width: 180, height: 180)
                .rotationEffect(.degrees(-90))
                .rotationEffect(.degrees(spinAngle))
            // Densidad ósea (interno)
            Circle()
                .trim(from: 0, to: max(0, min(1, animatedBone)))
                .stroke(Color.fgBone, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .frame(width: 140, height: 140)
                .rotationEffect(.degrees(-90))
                .rotationEffect(.degrees(spinAngle))
            // Etiquetas centrales
            VStack(spacing: 6) {
                Text("\(Int(max(0, min(1, animatedEnergy)) * 100))%")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.fgPrimary)
                Text(phaseName)
                    .font(.caption)
                    .foregroundColor(.fgTextSecondary)
            }
        }
        .onAppear {
            let c = max(0, min(1, cycle))
            let e = max(0, min(1, energy))
            let b = max(0, min(1, boneDensity))
            // Animaciones secuenciales
            animatedCycle = 0; animatedEnergy = 0; animatedBone = 0
            // Giro inicial de los anillos
            spinAngle = 0
            withAnimation(.easeInOut(duration: 1.2)) { spinAngle = 360 }
            withAnimation(.easeOut(duration: 1.0)) { animatedCycle = c }
            withAnimation(.easeOut(duration: 1.2).delay(0.1)) { animatedEnergy = e }
            withAnimation(.easeOut(duration: 1.4).delay(0.2)) { animatedBone = b }
        }
        .onChange(of: cycle) { _, newValue in
            withAnimation(.easeOut(duration: 0.8)) { animatedCycle = max(0, min(1, newValue)) }
        }
        .onChange(of: energy) { _, newValue in
            withAnimation(.easeOut(duration: 0.8)) { animatedEnergy = max(0, min(1, newValue)) }
        }
        .onChange(of: boneDensity) { _, newValue in
            withAnimation(.easeOut(duration: 0.8)) { animatedBone = max(0, min(1, newValue)) }
        }
    }

    var phaseName: String {
        let v = max(0, min(1, cycle))
        if v < 0.25 { return "Menstruación" }
        else if v < 0.5 { return "Folicular" }
        else if v < 0.75 { return "Ovulación" }
        else { return "Lútea" }
    }
}

// Fila de pendientes estilo Reminders
struct PendingItemRow: View {
    @Binding var item: AppPendingItem

    var body: some View {
        HStack {
            Button(action: { item.isDone.toggle() }) {
                ZStack {
                    Circle()
                        .stroke(item.isDone ? Color.fgAccent : Color.fgTextSecondary, lineWidth: 2)
                        .frame(width: 22, height: 22)
                    if item.isDone {
                        Circle()
                            .fill(Color.fgAccent)
                            .frame(width: 14, height: 14)
                    }
                }
            }
            .buttonStyle(.plain)

            Text(item.title)
                .foregroundColor(.fgPrimary)
                .strikethrough(item.isDone, color: .fgAccent)
            Spacer()
        }
        .padding(10)
        .background(Color.white)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture { item.isDone.toggle() }
    }
}


 


struct CyclePhaseBannerView: View {
    var phaseValue: Double
    @Binding var isExpanded: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "chevron.down")
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    .foregroundColor(.fgAccent)
                Text(phaseTitle)
                    .foregroundColor(.fgPrimary)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Spacer()
            }
            .contentShape(Rectangle())
            .onTapGesture { withAnimation { isExpanded.toggle() } }

            if isExpanded {
                Text(phaseDescription)
                    .font(.caption)
                    .foregroundColor(.fgTextSecondary)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
        )
        .padding(.horizontal)
    }

    var phaseTitle: String {
        let name = phaseNameFor(phaseValue)
        switch name {
        case "Folicular":
            return "Fase folicular (sube rendimiento)"
        case "Ovulación":
            return "Fase de ovulación (alta energía)"
        case "Lútea":
            return "Fase lútea (enfoque en recuperación)"
        default:
            return "Fase de menstruación (baja energía)"
        }
    }

    var phaseDescription: String {
        "Toca el banner para ver detalles."
    }
}


struct TipsBannerView: View {
    @Binding var isExpanded: Bool
    var nutritionTips: [String] = []
    var exerciseTips: [String] = []
    var dailyTips: [String] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "lightbulb")
                    .foregroundColor(.fgAccent)
                Text("Tips del día")
                    .foregroundColor(.fgPrimary)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Spacer()
                Image(systemName: "chevron.down")
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    .foregroundColor(.fgAccent)
            }
            .contentShape(Rectangle())
            .onTapGesture { withAnimation { isExpanded.toggle() } }
            
            if isExpanded {
                VStack(alignment: .leading, spacing: 10) {
                    if !nutritionTips.isEmpty {
                        Text("Nutrición")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.fgPrimary)
                        ForEach(nutritionTips, id: \.self) { tip in
                            Text("• \(tip)")
                                .font(.caption)
                                .foregroundColor(.fgTextSecondary)
                        }
                    }
                    if !exerciseTips.isEmpty {
                        Text("Ejercicio")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.fgPrimary)
                        ForEach(exerciseTips, id: \.self) { tip in
                            Text("• \(tip)")
                                .font(.caption)
                                .foregroundColor(.fgTextSecondary)
                        }
                    }
                    if !dailyTips.isEmpty {
                        Text("Vida diaria")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.fgPrimary)
                        ForEach(dailyTips, id: \.self) { tip in
                            Text("• \(tip)")
                                .font(.caption)
                                .foregroundColor(.fgTextSecondary)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
        )
        .padding(.horizontal)
    }
}


// Nuevo: mapa de fase del ciclo a etapa de rendimiento
fileprivate func performanceStageFor(_ v: Double) -> String {
    let clamped = max(0, min(1, v))
    if clamped < 0.25 { return "etapa de bajo rendimiento" }
    else if clamped < 0.5 { return "etapa de rendimiento en aumento" }
    else if clamped < 0.75 { return "etapa de alto rendimiento" }
    else { return "etapa de enfoque en recuperación" }
}

// IA basada en reglas: generar recomendaciones de nutrición, ejercicio y vida diaria
    fileprivate func generateRecommendations(
        cycle: Double,
        energy: Double,
        boneDensity: Double,
        hasInjury: Bool,
        injuryType: String?,
        injuryStage: String?
    ) -> (nutrition: [String], exercise: [String], daily: [String]) {
    let c = max(0, min(1, cycle))
    let e = max(0, min(1, energy))
    let b = max(0, min(1, boneDensity))
    let phase = phaseNameFor(c)

    var nutrition: [String] = []
    var exercise: [String] = []
    var daily: [String] = []

    // Reglas por lesión generales
    if hasInjury {
        let stage = (injuryStage ?? "").lowercased()
        // Base común
        nutrition += [
            "Aumenta proteína magra (1.6–2.2 g/kg)",
            "Alimentos antiinflamatorios (omega-3, cúrcuma, jengibre)",
            "Colágeno + vitamina C (caldo de huesos, cítricos)"
        ]
        daily += [
            "Dormir 7–9 h y gestionar estrés",
            "Evitar alcohol y tabaco para favorecer recuperación"
        ]
        // Etapa/severidad de lesión
        if stage.contains("aguda") || stage.contains("grave") {
            exercise += [
                "Evita alto impacto y cargas pesadas",
                "Prioriza RICE (reposo, hielo, compresión, elevación)",
                "Movilidad suave y respiración"
            ]
            daily += [
                "Eleva la zona lesionada si aplica",
                "Consulta profesional si dolor severo"
            ]
        } else if stage.contains("subag") || stage.contains("moderada") { // subaguda/moderada
            exercise += [
                "Carga progresiva con isométricos",
                "Movilidad controlada sin dolor",
                "Fortalecimiento alrededor de la articulación"
            ]
            daily += [
                "Monitoriza dolor/edema tras sesiones",
                "Registra avances y tolerancia"
            ]
        } else if stage.contains("rehab") || stage.contains("retorno") || stage.contains("leve") {
            exercise += [
                "Retorno progresivo a la actividad",
                "Trabajo neuromuscular y técnica",
                "Control de volumen e intensidad"
            ]
            daily += [
                "Planifica descansos y recuperación activa",
                "Evita picos bruscos de carga"
            ]
        }
        // Tipo de lesión
        let type = (injuryType ?? "").lowercased()
        switch true {
        case type.contains("tobillo"):
            exercise += [
                "Propiocepción en superficies estables",
                "Fortalecer gemelos y movilidad dorsiflexión",
                "Evita terrenos irregulares al inicio"
            ]
            daily += ["Calzado con buen soporte"]
        case type.contains("rodilla"):
            exercise += [
                "Isométricos de cuádriceps (dolor tolerable)",
                "Activación de glúteos y técnica de sentadilla",
                "Evita flexión profunda temporalmente"
            ]
            daily += ["Evita posturas prolongadas de rodillas"]
        case type.contains("hombro"):
            exercise += [
                "Control escapular y rotaciones externas",
                "Evita sobrecargas en overhead",
                "Movilidad de tórax y columna dorsal"
            ]
            daily += ["Postura y ergonomía en escritorio"]
        case type.contains("espalda"):
            exercise += [
                "Estabilidad de core (McGill Big 3)",
                "Evita cargas pesadas temporales",
                "Movilidad suave de cadera"
            ]
            daily += ["Higiene postural y pausas activas"]
        case type.contains("muñeca") || type.contains("mano"):
            exercise += [
                "Fortalecimiento de agarre progresivo",
                "Evita soportar peso en flexión palmar",
                "Movilidad controlada de muñeca"
            ]
            daily += ["Usa soporte si hay tareas repetitivas"]
        default:
            break
        }
    }

    // Reglas por fase del ciclo
    switch phase {
    case "Menstruación":
        nutrition += [
            "Hierro y vitamina C (espinaca, lentejas, cítricos)",
            "Hidratación y electrolitos"
        ]
        exercise += [
            "Sesiones suaves: yoga, movilidad y caminata",
            "Reduce intensidad si hay dolor"
        ]
        daily += [
            "Compresas tibias y descanso extra",
            "Planifica tareas con menor carga cognitiva"
        ]
    case "Folicular":
        nutrition += [
            "Proteína magra y carbohidratos complejos",
            "Aumenta fibra y micronutrientes"
        ]
        exercise += [
            "Progresión de fuerza y técnica",
            "Interválicos moderados si la energía acompaña"
        ]
        daily += [
            "Buen momento para aprender y planificar",
            "Mantén hidratación constante"
        ]
    case "Ovulación":
        nutrition += [
            "Mantén proteína adecuada y buena hidratación",
            "Evita sobrecalentarte, añade frutas y verduras"
        ]
        exercise += [
            "Picos de potencia/velocidad si te sientes bien",
            "Cuida técnica y control articular"
        ]
        daily += [
            "Escucha señales corporales y evita exceso de riesgo",
            "Prioriza recuperación activa"
        ]
    default: // Lútea
        nutrition += [
            "Magnesio y B6 (legumbres, semillas, plátano)",
            "Carbohidratos complejos y reduce cafeína si hay síntomas"
        ]
        exercise += [
            "Reduce volumen/intensidad hacia el final de la fase",
            "Más trabajo de movilidad y fuerza controlada"
        ]
        daily += [
            "Gestión de estrés y sueño consistente",
            "Planifica pausas y autocuidado"
        ]
    }

    // Modulación por energía
    if e < 0.4 {
        exercise += [
            "Enfoque en técnica y movilidad ligera",
            "Sesiones cortas o caminatas activas"
        ]
        daily += [
            "Toma siestas breves si lo necesitas",
            "Prioriza comidas simples y nutritivas"
        ]
    } else if e > 0.7 {
        exercise += [
            "Fuerza compuesta (sentadillas, empujes, tracciones)",
            "Interválicos de alta intensidad con buena recuperación"
        ]
        nutrition += [
            "Ajusta carbohidratos alrededor del entrenamiento",
            "Incluye proteína post-entreno"
        ]
    }

    // Modulación por densidad ósea
    if b < 0.6 {
        nutrition += [
            "Calcio (lácteos, sardinas, tofu) y vitamina D",
            "Vitamina K2 (fermentados/quesos) si aplicable"
        ]
        exercise += [
            "Fuerza 2–3x/semana, impacto progresivo",
            "Evita saltos si hay lesión"
        ]
        daily += [
            "Exposición solar responsable para vitamina D",
            "Consulta periódica de salud ósea"
        ]
    } else if b > 0.8 {
        nutrition += [
            "Optimiza proteína y micronutrientes",
            "Hidratación adecuada"
        ]
        exercise += [
            "Puedes sostener mayor carga si no hay dolor",
            "Mantén técnica para prevenir lesiones"
        ]
    }

    return (nutrition, exercise, daily)
}



    
struct ChatBotView: View {
    struct ChatMessage: Identifiable {
        let id = UUID()
        let text: String
        let isUser: Bool
        let timestamp: Date
    }

    @AppStorage("hasInjury") private var hasInjury: Bool = false
    @AppStorage("injuryType") private var injuryType: String = ""
    @AppStorage("injuryStage") private var injuryStage: String = ""
    @AppStorage("injuryStartDate") private var injuryStartDate: String = ""

    @State private var messages: [ChatMessage] = []
    @State private var inputText: String = ""

    var body: some View {
        VStack(spacing: 12) {
            // Resumen persistente de lesión
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: hasInjury ? "bandage.fill" : "bandage")
                        .foregroundColor(.fgAccent)
                    Text("Estado de lesión")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.fgPrimary)
                    Spacer()
                }
                .padding(.bottom, 4)
                Text(hasInjury ? "Con lesión" : "Sin lesión")
                    .font(.caption)
                    .foregroundColor(.fgTextSecondary)
                if !injuryType.isEmpty {
                    Text("Tipo: \(injuryType)")
                        .font(.caption)
                        .foregroundColor(.fgTextSecondary)
                }
                if !injuryStage.isEmpty {
                    Text("Etapa: \(injuryStage)")
                        .font(.caption)
                        .foregroundColor(.fgTextSecondary)
                }
                if !injuryStartDate.isEmpty {
                    Text("Inicio: \(injuryStartDate)")
                        .font(.caption)
                        .foregroundColor(.fgTextSecondary)
                }
                // Acciones rápidas
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button(action: { setInjuryStatus(true) }) {
                            ChipView(title: "Tengo lesión", selected: hasInjury)
                        }
                        Button(action: { setInjuryStatus(false) }) {
                            ChipView(title: "No tengo lesión", selected: !hasInjury)
                        }
                        // Tipos comunes
                        ForEach(["Tobillo","Rodilla","Hombro","Espalda","Muñeca"], id: \.self) { t in
                            Button(action: { setInjuryType(t) }) {
                                ChipView(title: t, selected: injuryType == t)
                            }
                        }
                        // Etapas
                        ForEach(["Aguda","Subaguda","Rehabilitación"], id: \.self) { s in
                            Button(action: { setInjuryStage(s) }) {
                                ChipView(title: s, selected: injuryStage == s)
                            }
                        }
                    }
                }
            }
            .padding()
            .background(Color.white)
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.fgAccent.opacity(0.12), lineWidth: 1))

            // Mensajes
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(messages) { msg in
                        HStack {
                            if msg.isUser { Spacer() }
                            Text(msg.text)
                                .padding(10)
                                .background(msg.isUser ? Color.fgAccent.opacity(0.12) : Color.white)
                                .foregroundColor(.fgPrimary)
                                .cornerRadius(12)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.fgAccent.opacity(0.12), lineWidth: 1))
                            if !msg.isUser { Spacer() }
                        }
                    }
                }
                .padding(.horizontal)
            }
            .background(Color.fgBackground)

            // Entrada
            HStack(spacing: 8) {
                TextField("Escribe aquí...", text: $inputText)
                    .textFieldStyle(.roundedBorder)
                Button(action: sendMessage) {
                    Image(systemName: "paperplane.fill")
                        .foregroundColor(.white)
                        .padding(8)
                        .background(Color.fgAccent)
                        .cornerRadius(8)
                }
                .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal)
        }
        .background(Color.fgBackground.ignoresSafeArea())
        .onAppear {
            if messages.isEmpty {
                let welcome = "Hola, soy tu asistente. Puedes contarme si tienes una lesión, el tipo (p.ej., rodilla) y la etapa (aguda, subaguda, rehabilitación). Lo recordaré para acompañarte en el proceso."
                messages.append(ChatMessage(text: welcome, isUser: false, timestamp: Date()))
            }
        }
    }

    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        messages.append(ChatMessage(text: text, isUser: true, timestamp: Date()))
        inputText = ""
        let reply = handleUserInput(text)
        messages.append(ChatMessage(text: reply, isUser: false, timestamp: Date()))
    }

    private func handleUserInput(_ text: String) -> String {
        let lower = text.lowercased()
        // Detectar estado de lesión
        if lower.contains("tengo lesion") || lower.contains("tengo lesión") {
            setInjuryStatus(true)
        }
        if lower.contains("no tengo lesion") || lower.contains("no tengo lesión") {
            setInjuryStatus(false)
        }
        // Tipos
        for t in ["tobillo","rodilla","hombro","espalda","muñeca","mano"] {
            if lower.contains(t) { setInjuryType(t.capitalized) }
        }
        // Etapas
        if lower.contains("aguda") { setInjuryStage("Aguda") }
        if lower.contains("subag") { setInjuryStage("Subaguda") }
        if lower.contains("rehab") || lower.contains("retorno") { setInjuryStage("Rehabilitación") }

        // Respuesta guiada
        return guidedPlan()
    }

    private func setInjuryStatus(_ status: Bool) {
        hasInjury = status
        if status && injuryStartDate.isEmpty { injuryStartDate = isoDateString(Date()) }
    }
    private func setInjuryType(_ type: String) { injuryType = type }
    private func setInjuryStage(_ stage: String) { injuryStage = stage }

    private func guidedPlan() -> String {
        var parts: [String] = []
        if hasInjury {
            parts.append("He registrado que tienes lesión")
            if !injuryType.isEmpty { parts.append("Tipo: \(injuryType)") }
            if !injuryStage.isEmpty { parts.append("Etapa: \(injuryStage)") }
            if !injuryStartDate.isEmpty { parts.append("Inicio: \(injuryStartDate)") }
            parts.append("Te recomendaré nutrición, ejercicio y vida diaria acordes a tu proceso.")
            parts.append(nextStepsText())
        } else {
            parts.append("Perfecto, sin lesión. Te daré recomendaciones generales según tu ciclo y energía.")
        }
        return parts.joined(separator: "\n")
    }

    private func nextStepsText() -> String {
        let stage = injuryStage.lowercased()
        if stage.contains("aguda") {
            return "Plan (aguda): RICE, evitar impacto, movilidad suave, revisar dolor diariamente."
        } else if stage.contains("subag") {
            return "Plan (subaguda): isométricos y carga progresiva, control de técnica, seguimiento de tolerancia."
        } else if stage.contains("rehab") || stage.contains("retorno") {
            return "Plan (rehabilitación): retorno gradual a actividad, neuromuscular, controlar volumen e intensidad."
        } else {
            return "Define la etapa (aguda, subaguda, rehabilitación) para personalizar mejor el plan."
        }
    }

    private func isoDateString(_ date: Date) -> String {
        let df = ISO8601DateFormatter()
        return df.string(from: date)
    }
}

struct ChipView: View {
    let title: String
    let selected: Bool
    var body: some View {
        Text(title)
            .font(.caption)
            .foregroundColor(.fgPrimary)
            .padding(.vertical, 6)
            .padding(.horizontal, 10)
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke((selected ? Color.fgAccent : Color.fgAccent.opacity(0.12)), lineWidth: 1)
            )
    }
}

struct AssistantCardView: View {
    let text: String
    let primaryTitle: String
    let primaryAction: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text)
                .foregroundColor(.fgPrimary)
                .font(.subheadline)
            HStack {
                Button(action: primaryAction) {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.white)
                        Text(primaryTitle)
                            .foregroundColor(.white)
                            .font(.caption)
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                    .background(Color.fgAccent)
                    .cornerRadius(12)
                }
                Spacer(minLength: 0)
            }
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.fgAccent.opacity(0.12), lineWidth: 1))
    }
}


}
