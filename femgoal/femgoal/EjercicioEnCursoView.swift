//
//  EjercicioEnCursoView.swift
//  femgoal
//
//  Created by CETYS Universidad  on 03/11/25.
//

import SwiftUI

struct EjercicioEnCursoView: View {
    @Environment(\.dismiss) private var cerrar

    let workout: Workout
    @State private var currentSecond = 0
    @State private var timer: Timer? = nil
    @State private var currentExerciseIndex = 0

    // Ejercicios de la rutina (si es individual, solo un ejercicio)
    var ejercicios: [Workout] {
        workout.name == "Full Body Burn" ? [
            Workout(name: "Jumping Jacks", category: "Cardio", difficulty: "Intenso", suitableForInjury: false, description: "Saltos de tijera", duration: 5, pace: "—", calories: 40, elevationGain: 0),
            Workout(name: "Push Ups", category: "Fuerza", difficulty: "Intenso", suitableForInjury: false, description: "Flexiones de pecho", duration: 5, pace: "—", calories: 50, elevationGain: 0)
        ] : [workout]
    }

    // Duración total en segundos
    var duracionTotal: Int {
        ejercicios.map { $0.duration * 60 }.reduce(0, +)
    }

    // Porcentaje completado
    var porcentaje: Double {
        Double(currentSecond) / Double(duracionTotal)
    }

    var body: some View {
        VStack(spacing: 24) {
            Text("Ejercicio en curso")
                .font(.title2)
                .fontWeight(.bold)

            // Nombre del ejercicio actual
            if currentExerciseIndex < ejercicios.count {
                let currentEj = ejercicios[currentExerciseIndex]
                Text(currentEj.name)
                    .font(.headline)
                    .padding(.top)

                Text(currentEj.description)
                    .font(.body)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                HStack {
                    Text("Duración: \(currentEj.duration) min")
                    Spacer()
                    Text("Calorías: \(currentEj.calories) kcal")
                }
                .padding(.horizontal)
            }

            // Barra de progreso
            ProgressView(value: porcentaje)
                .progressViewStyle(LinearProgressViewStyle(tint: .blue))
                .padding(.horizontal)

            // Tiempo transcurrido
            Text("\(formatTime(seconds: currentSecond)) / \(formatTime(seconds: duracionTotal))")
                .font(.caption)
                .foregroundColor(.gray)

            // Botones
            HStack(spacing: 24) {
                Button(action: {
                    cerrar()
                    timer?.invalidate()
                }) {
                    Text("Cancelar")
                        .foregroundColor(.red)
                }
                
                Button(action: { startTimer() }) {
                    Text("Comenzar / Reanudar")
                        .foregroundColor(.white)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 16)
                        .background(Color.blue)
                        .cornerRadius(8)
                }
            }

            Spacer()
        }
        .padding()
        .onDisappear { timer?.invalidate() }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            currentSecond += 1

            // Avanzar al siguiente ejercicio si se completa el actual
            var segundosEjercicioActual = ejercicios[currentExerciseIndex].duration * 60
            let segundosAcumulados = ejercicios.prefix(currentExerciseIndex + 1).map { $0.duration * 60 }.reduce(0, +)
            if currentSecond >= segundosAcumulados && currentExerciseIndex < ejercicios.count - 1 {
                currentExerciseIndex += 1
            }

            // Finalizar rutina
            if currentSecond >= duracionTotal {
                timer?.invalidate()
                // Guardar como completado (podríamos llamar a una función de ActivityDiaryView)
                cerrar()
            }
        }
    }

    private func formatTime(seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}
