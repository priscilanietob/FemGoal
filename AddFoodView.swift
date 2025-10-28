import SwiftUI

struct FoodItem: Identifiable {
    let id = UUID()
    let name: String
    let calories: Int
}

struct AddFoodView: View {
    let mealType: String
    @State private var searchText = ""
    @Environment(\.dismiss) private var dismiss

    // Datos de ejemplo para el historial
    let historyItems = [
        FoodItem(name: "Arroz blanco", calories: 130),
        FoodItem(name: "Manzana", calories: 95),
        FoodItem(name: "Pasta", calories: 220),
        FoodItem(name: "Pollo a la plancha", calories: 165),
        FoodItem(name: "Ensalada verde", calories: 20),
        FoodItem(name: "Pan integral", calories: 80)
    ]

    
    init(mealType: String, initialSearchText: String? = nil) {
        self.mealType = mealType
        self._searchText = State(initialValue: initialSearchText ?? "")
    }

var body: some View {
        VStack(spacing: 20) {
            // Barra de búsqueda
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.fgPrimary.opacity(0.6))
                TextField("Buscar alimentos...", text: $searchText)
                    .textFieldStyle(.plain)
                    .foregroundColor(.fgPrimary)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 12)
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
            )
            .padding(.horizontal)

            // Tres botones de opciones
            HStack(spacing: 12) {
                ActionButton(icon: "barcode.viewfinder", title: "Escanear código") {
                    // Acción para escanear código de barras
                }
                ActionButton(icon: "mic.fill", title: "Registro por voz") {
                    // Acción para registro por voz
                }
                ActionButton(icon: "plus.circle.fill", title: "Agregar rápido") {
                    // Acción para agregar rápido
                }
            }
            .padding(.horizontal)

            // Sección de Historial
            VStack(alignment: .leading, spacing: 10) {
                Text("Historial")
                    .font(.headline)
                    .foregroundColor(.fgPrimary)

                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredHistoryItems) { item in
                            HistoryFoodRow(foodItem: item) {
                                addFoodItem(item)
                            }
                        }
                    }
                    .padding(.vertical, 4)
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

            Spacer()
        }
        .background(Color.fgBackground.ignoresSafeArea())
        .navigationTitle(mealType)
        .navigationBarTitleDisplayMode(.inline)
        // Eliminado: toolbar de perfil de staff
    }

    // Filtrar elementos del historial basado en la búsqueda
    var filteredHistoryItems: [FoodItem] {
        if searchText.isEmpty {
            return historyItems
        } else {
            return historyItems.filter { $0.name.lowercased().contains(searchText.lowercased()) }
        }
    }

    // Función para agregar un alimento
    func addFoodItem(_ item: FoodItem) {
        // Aquí se implementaría la lógica para agregar el alimento
        // Por ahora, simplemente cerramos la vista
        dismiss()
    }
}

struct HistoryFoodRow: View {
    let foodItem: FoodItem
    let onAdd: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(foodItem.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.fgPrimary)
                Text("\(foodItem.calories) kcal")
                    .font(.caption)
                    .foregroundColor(.fgTextSecondary)
            }
            Spacer()
            Button(action: onAdd) {
                Image(systemName: "plus")
                    .foregroundColor(.white)
                    .padding(8)
                    .background(Color.fgAccent)
                    .cornerRadius(8)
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
}

struct ActionButton: View {
    let icon: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.fgAccent)
                Text(title)
                    .font(.caption)
                    .foregroundColor(.fgPrimary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.fgAccent.opacity(0.12), lineWidth: 1)
            )
        }
    }
}

#Preview {
    NavigationView {
        AddFoodView(mealType: "Desayuno")
    }
}