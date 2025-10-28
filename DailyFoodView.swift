import SwiftUI

struct DailyFoodView: View {
    @State private var waterLiters: Double = 2.0
    @State private var goalCalories: Int = 1340
    @AppStorage("day_foodCalories") private var foodCalories: Int = 0
    @State private var exerciseCalories: Int = 0

    var remainingCalories: Int {
        goalCalories - foodCalories + exerciseCalories
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Título principal
                Text("Calorías restantes")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(Color.fgPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 10)

                // Panel de cálculo
                VStack(spacing: 14) {
                    HStack(spacing: 10) {
                        Text("\(goalCalories)")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(Color.fgPrimary)
                        Text("-")
                            .font(.title2)
                            .foregroundColor(Color.fgPrimary)
                        Text("\(foodCalories)")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(Color.fgPrimary)
                        Text("+")
                            .font(.title2)
                            .foregroundColor(Color.fgPrimary)
                        Text("\(exerciseCalories)")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(Color.fgPrimary)
                        Text("=")
                            .font(.title2)
                            .foregroundColor(Color.fgPrimary)
                        Text("\(remainingCalories)")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(Color.fgAccent)
                    }

                    HStack(spacing: 30) {
                        VStack { Text("Meta").font(.caption).foregroundColor(.gray) }
                        VStack { Text("Comida").font(.caption).foregroundColor(.gray) }
                        VStack { Text("Ejercicio").font(.caption).foregroundColor(.gray) }
                        VStack { Text("Restante").font(.caption).foregroundColor(.gray) }
                    }
                }
                .padding(16)
                .background(Color.white)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.fgAccent.opacity(0.25), lineWidth: 1)
                )

                // Secciones de comida
                VStack(spacing: 14) {
                    MealSectionView(mealName: "Desayuno")
                    MealSectionView(mealName: "Comida")
                    MealSectionView(mealName: "Cena")
                    MealSectionView(mealName: "Snack")
                }

                // Sección de agua
                VStack(spacing: 12) {
                    HStack {
                        Text("Agua")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(Color.fgPrimary)
                        Spacer()
                    }

                    HStack(spacing: 20) {
                        Button(action: {
                            if waterLiters > 0 { waterLiters -= 0.25 }
                        }) {
                            Image(systemName: "minus.circle.fill")
                                .font(.title2)
                                .foregroundColor(Color.fgAccent)
                        }

                        Text("\(waterLiters, specifier: "%.2f") L")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(Color.fgPrimary)
                            .frame(minWidth: 80)

                        Button(action: {
                            waterLiters += 0.25
                        }) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                                .foregroundColor(Color.fgAccent)
                        }
                    }
                }
                .padding(16)
                .background(Color.white)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.fgAccent.opacity(0.25), lineWidth: 1)
                )

                Spacer(minLength: 8)
            }
            .padding(.horizontal, 20)
        }
        .background(Color.fgBackground.ignoresSafeArea())
        // Eliminado: toolbar de perfil de staff
        .navigationTitle("Diario")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MealSectionView: View {
    var mealName: String

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text(mealName)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(Color.fgPrimary)
                Spacer()
                NavigationLink(destination: AddFoodView(mealType: mealName)) {
                    Text("Agregar alimento")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(Color.fgAccent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.fgAccent.opacity(0.1))
                        .cornerRadius(8)
                }
            }

            HStack {
                Text("Sin registros")
                    .font(.caption)
                    .foregroundColor(.gray)
                Spacer()
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.fgAccent.opacity(0.25), lineWidth: 1)
        )
    }
}

#Preview {
    NavigationView { DailyFoodView() }
}