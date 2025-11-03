//
//  ActivityCardView.swift
//  TuProyecto
//
//  Creado por [Tu Nombre] el [Fecha]
//

import SwiftUI

struct ActivityCardView: View {
    let entrada: ActivityEntry
    let alAlternarCompletado: () -> Void
    let alEliminar: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: iconoParaTipo(entrada.type))
                    .foregroundColor(.fgAccent)
                Text(entrada.type)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.fgPrimary)
                Spacer()
                Button(action: alAlternarCompletado) {
                    HStack(spacing: 6) {
                        Image(systemName: entrada.completed ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(entrada.completed ? .fgAccent : .fgAccent.opacity(0.6))
                        Text(entrada.completed ? "Completada" : "Pendiente")
                            .font(.caption)
                            .foregroundColor(.fgPrimary)
                    }
                }
            }

            Text("Duración: \(entrada.durationMinutes) min · Intensidad: \(entrada.intensity)")
                .font(.caption)
                .foregroundColor(.fgTextSecondary)

            Text(formatearFecha(entrada.date))
                .font(.caption2)
                .foregroundColor(.fgTextSecondary)

            if !entrada.notes.isEmpty {
                Text(entrada.notes)
                    .font(.caption)
                    .foregroundColor(.fgPrimary)
            }

            HStack {
                Spacer()
                Button(role: .destructive, action: alEliminar) {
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

    private func iconoParaTipo(_ tipo: String) -> String {
        switch tipo.lowercased() {
        case "fuerza": return "dumbbell"
        case "cardio": return "heart.fill"
        case "movilidad": return "figure.yoga"
        default: return "figure.run"
        }
    }

    private func formatearFecha(_ fecha: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_MX")
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: fecha)
    }
}
