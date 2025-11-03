//  HealthKitManager.swift
//  vital
//
//  Created by Assistant on 08/10/25.
//

import Foundation
import HealthKit
import Combine

class HealthKitManager: ObservableObject {
    private let healthStore = HKHealthStore()
    
    // Published properties for UI binding
    @Published var menstrualPhase: Double = 0.5
    @Published var boneDensity: Double = 0.75
    @Published var energyLevel: Double = 0.8
    @Published var isAuthorized = false
    
    // HealthKit data types we want to read (safe construction without force unwrap)
    private var typesToRead: Set<HKObjectType> {
        var set = Set<HKObjectType>()
        if let menstrual = HKObjectType.categoryType(forIdentifier: .menstrualFlow) {
            set.insert(menstrual)
        }
        if let heartRate = HKObjectType.quantityType(forIdentifier: .restingHeartRate) {
            set.insert(heartRate)
        }
        if let activeEnergy = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) {
            set.insert(activeEnergy)
        }
        return set
    }
    
    init() {
        requestAuthorization()
    }
    
    func requestAuthorization() {
        #if targetEnvironment(simulator)
        print("HealthKit no disponible en simulador – usando datos simulados")
        DispatchQueue.main.async {
            self.isAuthorized = false
            self.useSimulatedData()
        }
        #else
        // Verificar si HealthKit está disponible
        guard HKHealthStore.isHealthDataAvailable() else {
            print("HealthKit no está disponible en este dispositivo")
            // En dispositivos sin HealthKit, usar datos simulados
            DispatchQueue.main.async {
                self.isAuthorized = false
                self.useSimulatedData()
            }
            return
        }

        let readTypes = typesToRead
        guard !readTypes.isEmpty else {
            print("No hay tipos de HealthKit disponibles en esta versión del sistema – usando datos simulados")
            DispatchQueue.main.async {
                self.isAuthorized = false
                self.useSimulatedData()
            }
            return
        }

        // Solicitar autorización en dispositivo real
        healthStore.requestAuthorization(toShare: nil, read: readTypes) { [weak self] success, error in
            DispatchQueue.main.async {
                self?.isAuthorized = success
                if success {
                    print("HealthKit autorizado correctamente")
                    self?.fetchHealthData()
                } else {
                    print("HealthKit no autorizado, usando datos simulados")
                    if let error = error {
                        print("Error al autorizar HealthKit: \(error.localizedDescription)")
                    }
                    self?.useSimulatedData()
                }
            }
        }
        #endif
    }
    
    // Función para usar datos simulados cuando HealthKit no está disponible
    private func useSimulatedData() {
        print("Usando datos simulados para la demostración")
        
        // Forzar estado de fase lútea tardía en simulador
        menstrualPhase = 0.9   // cerca del final del ciclo
        boneDensity = 0.72     // estable
        energyLevel = 0.45     // energía más baja, enfoque en recuperación
        
        print("Datos simulados (Lútea tardía) - Fase menstrual: \(menstrualPhase), Densidad ósea: \(boneDensity), Energía: \(energyLevel)")
    }
    
    private func fetchHealthData() {
        fetchMenstrualData()
        fetchEnergyData()
        fetchBoneDensityData()
    }
    
    private func fetchMenstrualData() {
        guard let menstrualType = HKObjectType.categoryType(forIdentifier: .menstrualFlow) else { return }
        
        let calendar = Calendar.current
        let now = Date()
        let startDate = calendar.date(byAdding: .day, value: -30, to: now) ?? now
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: now, options: .strictStartDate)
        
        let query = HKSampleQuery(sampleType: menstrualType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { [weak self] _, samples, _ in
            
            DispatchQueue.main.async {
                if let samples = samples, !samples.isEmpty {
                    // Calcular fase del ciclo basado en los datos disponibles
                    let daysSinceLastFlow = self?.calculateDaysSinceLastMenstrualFlow(samples: samples) ?? 15
                    self?.menstrualPhase = self?.calculateMenstrualPhase(daysSince: daysSinceLastFlow) ?? 0.5
                } else {
                    // Usar valor por defecto si no hay datos
                    self?.menstrualPhase = 0.5
                }
            }
        }
        
        healthStore.execute(query)
    }
    
    private func fetchEnergyData() {
        guard let energyType = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) else { return }
        
        let calendar = Calendar.current
        let now = Date()
        let startDate = calendar.startOfDay(for: now)
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: now, options: .strictStartDate)
        
        let query = HKSampleQuery(sampleType: energyType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { [weak self] _, samples, _ in
            
            DispatchQueue.main.async {
                if let samples = samples as? [HKQuantitySample], !samples.isEmpty {
                    let totalEnergy = samples.reduce(0.0) { total, sample in
                        return total + sample.quantity.doubleValue(for: HKUnit.kilocalorie())
                    }
                    // Normalizar el nivel de energía (asumiendo 2000 kcal como 100%)
                    let normalized = min(totalEnergy / 2000.0, 1.0)
                    self?.energyLevel = normalized
                } else {
                    // Valor por defecto cuando no hay datos: 40%
                    self?.energyLevel = 0.4
                }
            }
        }
        
        healthStore.execute(query)
    }
    
    private func fetchBoneDensityData() {
        // La densidad ósea no se puede medir directamente con HealthKit
        // Usamos una aproximación basada en actividad física y edad
        guard let heartRateType = HKObjectType.quantityType(forIdentifier: .restingHeartRate) else { return }
        
        let calendar = Calendar.current
        let now = Date()
        let startDate = calendar.date(byAdding: .day, value: -7, to: now) ?? now
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: now, options: .strictStartDate)
        
        let query = HKSampleQuery(sampleType: heartRateType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { [weak self] _, samples, _ in
            
            DispatchQueue.main.async {
                if let samples = samples as? [HKQuantitySample], !samples.isEmpty {
                    let avgHeartRate = samples.reduce(0.0) { total, sample in
                        return total + sample.quantity.doubleValue(for: HKUnit.count().unitDivided(by: HKUnit.minute()))
                    } / Double(samples.count)
                    
                    // Aproximación: frecuencia cardíaca más baja generalmente indica mejor condición física
                    // Normalizar entre 60-100 bpm
                    let normalizedRate = max(0.0, min(1.0, (100.0 - avgHeartRate) / 40.0))
                    self?.boneDensity = normalizedRate
                } else {
                    self?.boneDensity = 0.75 // Valor por defecto
                }
            }
        }
        
        healthStore.execute(query)
    }
    
    private func calculateDaysSinceLastMenstrualFlow(samples: [HKSample]) -> Int {
        let sortedSamples = samples.sorted { $0.startDate > $1.startDate }
        
        if let lastSample = sortedSamples.first {
            let daysSince = Calendar.current.dateComponents([.day], from: lastSample.startDate, to: Date()).day ?? 15
            return daysSince
        }
        
        return 15 // Valor por defecto
    }
    
    private func calculateMenstrualPhase(daysSince: Int) -> Double {
        // Ciclo típico de 28 días
        let cycleDay = daysSince % 28
        
        switch cycleDay {
        case 0...5: // Menstruación
            return 0.2
        case 6...13: // Fase folicular
            return 0.5
        case 14...16: // Ovulación
            return 0.6
        case 17...28: // Fase lútea (tardía hacia el final)
            return 0.85
        default:
            return 0.5
        }
    }
    
    func refreshData() {
        #if targetEnvironment(simulator)
        useSimulatedData()
        #else
        fetchHealthData()
        #endif
    }
}

