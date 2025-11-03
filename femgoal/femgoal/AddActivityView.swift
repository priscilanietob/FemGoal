//
//  AddActivityView.swift
//  TuProyecto
//
//  Creado por [Tu Nombre] el [Fecha]
//

import SwiftUI

struct AddActivityView: View {
    var alGuardar: (ActivityEntry) -> Void
    @Environment(\.dismiss) private var cerrar

    @State private var tipo: String = "Fuerza"
    @State private var duracionMinutos: Int = 45
    @State private var intensidad: String = "Media"
    @State private var fecha: Date = Date()
    @State private var notas: String = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Tipo de ejercicio")) {
                    Picker("Tipo", selection: $tipo) {
                        ForEach(["Fuerza", "Cardio", "Movilidad", "Otro"], id: \.self) { t in
                            Text(t).tag(t)
                        }
                    }
                }

                Section(header: Text("Duración")) {
                    Stepper(value: $duracionMinutos, in: 5...240, step: 5) {
                        Text("\(duracionMinutos) minutos")
                    }
                }

                Section(header: Text("Intensidad")) {
                    Picker("Intensidad", selection: $intensidad) {
                        ForEach(["Baja", "Media", "Alta"], id: \.self) { i in
                            Text(i).tag(i)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section(header: Text("Fecha")) {
                    DatePicker("", selection: $fecha, displayedComponents: [.date, .hourAndMinute])
                        .labelsHidden()
                }

                Section(header: Text("Notas")) {
                    TextField("Opcional", text: $notas)
                }
            }
            .navigationTitle("Agregar actividad")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cerrar") { cerrar() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Guardar") {
                        let nuevaEntrada = ActivityEntry(
                            date: fecha,
                            type: tipo,
                            durationMinutes: duracionMinutos,
                            intensity: intensidad,
                            notes: notas,
                            completed: false
                        )
                        alGuardar(nuevaEntrada)
                        cerrar()
                    }
                }
            }
        }
    }
}
