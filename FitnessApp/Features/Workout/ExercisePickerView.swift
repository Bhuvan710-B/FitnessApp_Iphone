import SwiftUI

public struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    public var onSelect: (ExerciseItem) -> Void
    
    @State private var searchText = ""
    @State private var selectedMuscleFilter: MuscleGroup? = nil
    
    public init(onSelect: @escaping (ExerciseItem) -> Void) {
        self.onSelect = onSelect
    }
    
    private var filteredExercises: [ExerciseItem] {
        var list = ExerciseCatalog.allExercises
        
        if let muscle = selectedMuscleFilter {
            list = list.filter { $0.primaryMuscle == muscle || $0.secondaryMuscles.contains(muscle) }
        }
        
        if !searchText.isEmpty {
            list = list.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.primaryMuscle.rawValue.localizedCaseInsensitiveContains(searchText) ||
                $0.equipment.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return list
    }
    
    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Muscle Filter Scroll
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button {
                            selectedMuscleFilter = nil
                        } label: {
                            Text("All")
                                .font(.caption.bold())
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(selectedMuscleFilter == nil ? Color.blue : Color(UIColor.tertiarySystemFill))
                                .foregroundStyle(selectedMuscleFilter == nil ? Color.white : Color.primary)
                                .clipShape(Capsule())
                        }
                        
                        ForEach(MuscleGroup.allCases) { muscle in
                            Button {
                                selectedMuscleFilter = muscle
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: muscle.systemImage)
                                    Text(muscle.rawValue)
                                }
                                .font(.caption.bold())
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(selectedMuscleFilter == muscle ? muscle.tintColor : Color(UIColor.tertiarySystemFill))
                                .foregroundStyle(selectedMuscleFilter == muscle ? Color.white : Color.primary)
                                .clipShape(Capsule())
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }
                
                Divider()
                
                // Exercise List
                List(filteredExercises) { exercise in
                    Button {
                        onSelect(exercise)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(exercise.primaryMuscle.tintColor.opacity(0.12))
                                    .frame(width: 40, height: 40)
                                Image(systemName: exercise.primaryMuscle.systemImage)
                                    .font(.subheadline)
                                    .foregroundStyle(exercise.primaryMuscle.tintColor)
                            }
                            
                            VStack(alignment: .leading, spacing: 3) {
                                Text(exercise.name)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.primary)
                                Text("\(exercise.primaryMuscle.rawValue) • \(exercise.equipment)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(Color.blue)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.plain)
            }
            .searchable(text: $searchText, prompt: "Search exercises by name or equipment")
            .scrollDismissesKeyboard(.immediately)
            .dismissKeyboardOnTap()
            .navigationTitle("Select Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

