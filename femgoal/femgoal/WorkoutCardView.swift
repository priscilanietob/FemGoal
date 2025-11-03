//
//  WorkoutCardView.swift
//  femgoal
//
//  Created by CETYS Universidad  on 03/11/25.
//

import SwiftUI

struct WorkoutCardView: View {
    let workout: Workout

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Título y categoría
            HStack {
                Text(workout.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.fgPrimary)
                Spacer()
                Text(workout.category)
                    .font(.caption)
                    .padding(6)
                    .background(Color.fgAccent.opacity(0.1))
                    .cornerRadius(8)
            }

            // Intensidad y apto para lesión
            HStack(spacing: 10) {
                Label(workout.difficulty, systemImage: "bolt.fill")
                    .font(.caption2)
                    .foregroundColor(.fgTextSecondary)

                if workout.suitableForInjury {
                    Label("Apto con lesión", systemImage: "figure.walk")
                        .font(.caption2)
                        .foregroundColor(.fgTextSecondary)
                }
            }

            // Descripción resumida
            Text(workout.description)
                .font(.caption)
                .foregroundColor(.fgTextSecondary)
                .lineLimit(2)
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.fgAccent.opacity(0.15), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

#Preview {
    WorkoutCardView(workout: Workout(
        name: "Full Body Burn",
        category: "Cardio",
        difficulty: "Intenso",
        suitableForInjury: false,
        description: "Rutina completa enfocada en resistencia y fuerza.",
        duration: 30,
        pace: "7:30 min/km",
        calories: 280,
        elevationGain: 10
    ))
    .padding()
    .previewLayout(.sizeThatFits)
}
