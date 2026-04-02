



import SwiftUI

struct CircleBoundarySheet: View {
    @ObservedObject var viewModel: SupervisorViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                Section("Set Radius") {
                    HStack {
                        Text("Distance")
                        Spacer()
                        Text("\(Int(viewModel.circleRadius)) m")
                            .foregroundColor(.secondary)
                            .monospacedDigit()
                    }

                    Slider(value: $viewModel.circleRadius, in: 50...10000, step: 50)
                        .accentColor(.green)

                    HStack {
                        Text("Or type meters:")
                        Spacer()
                        TextField("Meters", value: $viewModel.circleRadius, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("m").foregroundColor(.secondary)
                    }
                }

                Section("Summary") {
                    if let asset = viewModel.selectedAsset {
                        Label("Centered on: \(asset.name)", systemImage: "mappin.circle.fill")
                            .foregroundColor(.green)
                        Text(String(format: "%.4f, %.4f", asset.latitude, asset.longitude))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Text("\(Int(viewModel.circleRadius)) m = \(String(format: "%.2f", viewModel.circleRadius / 1000)) km")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section {
                    Button(action: viewModel.createCircleBoundary) {
                        Label("Create Circle Boundary", systemImage: "circle.badge.plus")
                            .frame(maxWidth: .infinity)
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.green)
                }
            }
            .navigationTitle("Circle Boundary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
