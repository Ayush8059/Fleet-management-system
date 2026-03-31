import SwiftUI
import Foundation

// MARK: - Local Theme (Ensuring scope visibility and avoiding inference issues)
enum InventoryTheme {
    static let tealAccent      = Color(red: 0.10, green: 0.65, blue: 0.85)
    static let background      = Color(uiColor: .systemGroupedBackground)
    static let cardBackground  = Color(uiColor: .secondarySystemGroupedBackground)
    static let secondaryCard   = Color(uiColor: .tertiarySystemGroupedBackground)
    static let tealMild        = tealAccent.opacity(0.12)
    static let priorityHigh    = Color(red: 0.95, green: 0.35, blue: 0.35)
    static let priorityMedium  = Color(red: 0.99, green: 0.65, blue: 0.20)
    static let priorityLow     = Color(red: 0.25, green: 0.78, blue: 0.55)
}

public struct InventoryItem: Identifiable, Codable {
    public var id: String = UUID().uuidString
    public var name: String
    public var quantity: Int
    public var price: Double
    public var status: String

    public enum CodingKeys: String, CodingKey {
        case id, name, quantity, price, status
    }
    
    public init(id: String = UUID().uuidString, name: String, quantity: Int, price: Double, status: String) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.price = price
        self.status = status
    }
}

// MARK: - Inventory View
struct InventoryView: View {
    @State private var selectedFilter = 0
    @State private var showingInventoryEntry = false
    @State private var inventoryItems: [InventoryItem] = []
    @State private var searchText = ""

    var mergedItems: [InventoryItem] {
        var itemDict: [String: InventoryItem] = [:]
        for item in inventoryItems {
            if let existingItem = itemDict[item.name] {
                itemDict[item.name] = InventoryItem(
                    id: existingItem.id,
                    name: existingItem.name,
                    quantity: existingItem.quantity + item.quantity,
                    price: existingItem.price,
                    status: item.status
                )
            } else {
                itemDict[item.name] = item
            }
        }
        return Array(itemDict.values).sorted { $0.name < $1.name }
    }

    var filteredItems: [InventoryItem] {
        let items = mergedItems.filter {
            searchText.isEmpty || $0.name.lowercased().contains(searchText.lowercased())
        }
        if selectedFilter == 1 {
            return items.filter { $0.status == "Low Stock" || $0.status == "Critical" }
        }
        return items
    }

    var body: some View {
        NavigationView {
            ZStack {
                InventoryTheme.background.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Search Bar
                    HStack {
                        TextField("Search spare parts...", text: $searchText)
                            .padding(12)
                            .background(InventoryTheme.cardBackground)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.black.opacity(0.05), lineWidth: 1)
                            )
                        
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                            .padding(.trailing, 8)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 20)

                    // Info Cards
                    HStack(spacing: 16) {
                        InventorySummaryCard(
                            title: "TOTAL PARTS",
                            icon: "cube.box.fill",
                            value: "\(mergedItems.count)",
                            subtitle: "Unique items"
                        )
                        
                        InventorySummaryCard(
                            title: "LOW STOCK",
                            icon: "exclamationmark.triangle.fill",
                            value: "\(mergedItems.filter { $0.status == "Low Stock" || $0.status == "Critical" }.count)",
                            subtitle: "Needs restocking"
                        )
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)

                    // Filter Picker
                    Picker("", selection: $selectedFilter) {
                        Text("All Items").tag(0)
                        Text("Issues Only").tag(1)
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)

                    // Inventory List
                    List {
                        ForEach(filteredItems) { item in
                            InventoryItemRow(item: item)
                                .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        deleteItem(item)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .listStyle(.plain)
                    .refreshable {
                        fetchInventoryItems()
                    }
                }
            }
            .navigationTitle("Inventory")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingInventoryEntry = true }) {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(InventoryTheme.tealAccent)
                            .frame(width: 32, height: 32)
                            .background(.ultraThinMaterial, in: Circle())
                            .overlay(
                                Circle()
                                    .stroke(InventoryTheme.tealAccent.opacity(0.28), lineWidth: 1)
                            )
                            .shadow(color: InventoryTheme.tealAccent.opacity(0.10), radius: 8, x: 0, y: 4)
                    }
                }
            }
            .sheet(isPresented: $showingInventoryEntry) {
                AddInventoryView(inventoryItems: $inventoryItems)
                    .accentColor(InventoryTheme.tealAccent)
            }
            .onAppear {
                fetchInventoryItems()
            }
        }
    }

    private func fetchInventoryItems() {
        FirestoreService.shared.fetchInventoryItems { items in
            self.inventoryItems = items
        }
    }

    private func deleteItem(_ item: InventoryItem) {
        FirestoreService.shared.deleteInventoryItem(itemID: item.id) { success, error in
            if success {
                withAnimation {
                    inventoryItems.removeAll { $0.id == item.id }
                }
            } else {
                // print("❌ Error deleting item: \(error?.localizedDescription ?? "Unknown")")
            }
        }
    }
}

// MARK: - Supporting Views

struct InventorySummaryCard: View {
    let title: String
    let icon: String
    let value: String
    let subtitle: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(InventoryTheme.tealAccent)
                Spacer()
                Text(title)
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1)
                    .foregroundColor(.secondary)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.system(size: 24, weight: .bold))
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
        }
        .padding(16)
        .background(InventoryTheme.cardBackground)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
    }
}

struct InventoryItemRow: View {
    let item: InventoryItem
    
    private var statusColor: Color {
        switch item.status {
        case "Critical": return InventoryTheme.priorityHigh
        case "Low Stock": return InventoryTheme.priorityMedium
        default: return InventoryTheme.priorityLow
        }
    }

    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(InventoryTheme.tealMild)
                    .frame(width: 44, height: 44)
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.system(size: 18))
                    .foregroundColor(InventoryTheme.tealAccent)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.headline)
                Text("Unit Price: $\(item.price, specifier: "%.2f")")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 6) {
                Text("\(item.quantity)")
                    .font(.system(size: 18, weight: .bold))
                
                Text(item.status)
                    .font(.system(size: 9, weight: .bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(statusColor.opacity(0.12))
                    .foregroundColor(statusColor)
                    .clipShape(Capsule())
            }
        }
        .padding(16)
        .background(InventoryTheme.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.primary.opacity(0.06), lineWidth: 1)
        )
    }
}

struct AddInventoryView: View {
    @State private var partName = ""
    @State private var customPartName = ""
    @State private var quantity = ""
    @State private var pricePerUnit = ""
    @State private var label = "In Stock"
    @Environment(\.presentationMode) var presentationMode
    @Binding var inventoryItems: [InventoryItem]
    
    private let availableParts = ["Engine Oil", "Gear Oil", "Brake Pads", "Tires", "Filters", "Coolant"]
    private let customPartOption = "Add New Part"
    
    private var selectedPartName: String {
        partName == customPartOption ? customPartName.trimmingCharacters(in: .whitespacesAndNewlines) : partName
    }
    
    private var isAddingCustomPart: Bool {
        partName == customPartOption
    }
    
    private var isSaveDisabled: Bool {
        selectedPartName.isEmpty || quantity.isEmpty || pricePerUnit.isEmpty
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                InventoryTheme.background.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Form Card
                        VStack(spacing: 20) {
                            // Part Name Selection
                            VStack(alignment: .leading, spacing: 8) {
                                Text("PART NAME")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                
                                Menu {
                                    ForEach(availableParts, id: \.self) { part in
                                        Button(part) { partName = part }
                                    }
                                    
                                    Divider()
                                    Button(customPartOption) { partName = customPartOption }
                                } label: {
                                    HStack {
                                        Text(partName.isEmpty ? "Select a part" : selectedPartName.isEmpty ? customPartOption : selectedPartName)
                                            .foregroundStyle(partName.isEmpty ? .secondary : .primary)
                                        Spacer()
                                        Image(systemName: "chevron.down")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding()
                                    .background(InventoryTheme.secondaryCard)
                                    .cornerRadius(12)
                                }
                            }
                            
                            if isAddingCustomPart {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("NEW PART NAME")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(.secondary)
                                    
                                    TextField("Enter spare part name", text: $customPartName)
                                        .padding()
                                        .background(InventoryTheme.secondaryCard)
                                        .cornerRadius(12)
                                }
                            }
                            
                            // Quantity & Price
                            HStack(spacing: 16) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("QUANTITY")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(.secondary)
                                    
                                    TextField("0", text: $quantity)
                                        .keyboardType(.numberPad)
                                        .padding()
                                        .background(InventoryTheme.secondaryCard)
                                        .cornerRadius(12)
                                }
                                
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("UNIT PRICE ($)")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(.secondary)
                                    
                                    TextField("0.00", text: $pricePerUnit)
                                        .keyboardType(.decimalPad)
                                        .padding()
                                        .background(InventoryTheme.secondaryCard)
                                        .cornerRadius(12)
                                }
                            }
                            
                            // Stock Status
                            VStack(alignment: .leading, spacing: 12) {
                                Text("STOCK STATUS")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                
                                Picker("Label", selection: $label) {
                                    Text("In Stock").tag("In Stock")
                                    Text("Low Stock").tag("Low Stock")
                                    Text("Critical").tag("Critical")
                                }
                                .pickerStyle(SegmentedPickerStyle())
                            }
                        }
                        .padding(20)
                        .background(InventoryTheme.cardBackground)
                        .cornerRadius(20)
                        .padding(.horizontal, 20)
                    }
                    .padding(.top, 24)
                }
            }
            .navigationTitle("Add Spare Part")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveItem()
                    }
                    .disabled(isSaveDisabled)
                }
            }
        }
    }
    
    private func saveItem() {
        let quantityInt = Int(quantity) ?? 0
        let priceDouble = Double(pricePerUnit) ?? 0.0
        let newItem = InventoryItem(
            name: selectedPartName,
            quantity: quantityInt,
            price: priceDouble,
            status: label
        )
        
        FirestoreService.shared.addInventoryItem(newItem) { success, error in
            if success {
                DispatchQueue.main.async {
                    inventoryItems.append(newItem)
                    presentationMode.wrappedValue.dismiss()
                }
            } else {
                // print("❌ Error saving inventory item: \(error?.localizedDescription ?? "Unknown error")")
            }
        }
    }
}

// MARK: - Preview
#Preview {
    InventoryView()
        .preferredColorScheme(.dark)
}

//markkkk
