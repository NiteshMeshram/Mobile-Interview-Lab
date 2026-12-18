import SwiftUI
import SwiftData


struct InspectionListView: View {
    // MARK: - ViewModel

    @StateObject private var viewModel: InspectionListViewModel
    @StateObject private var backendHealthViewModel: BackendHealthViewModel
    @State private var showingInspectionForm = false
    @State private var selectedInspection: Inspection?
    @State private var showInspectionDetails = false
    private let customerRepository: CustomerRepository
    private let meterRepository: MeterRepository

    // MARK: - Initialization

    init(
        repository: InspectionRepository,
        customerRepository: CustomerRepository,
        meterRepository: MeterRepository,
        syncCoordinator: SyncCoordinator,
        backendHealthChecking: BackendHealthChecking
    ) {
        self.customerRepository = customerRepository
        self.meterRepository = meterRepository

        _viewModel = StateObject(
            wrappedValue: InspectionListViewModel(
                repository: repository,
                customerRepository: customerRepository,
                meterRepository: meterRepository,
                videoStorageService: LocalVideoStorageService(),
                syncCoordinator: syncCoordinator
            )
        )

        _backendHealthViewModel = StateObject(
            wrappedValue: BackendHealthViewModel(
                healthChecking: backendHealthChecking
            )
        )
    }


    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                backendHealthIndicator
                Group {
                    if viewModel.isLoading {
                        ProgressView("Loading inspections...")
                    } else if let errorMessage = viewModel.errorMessage {
                        ContentUnavailableView(
                            "Unable to Load Inspections",
                            systemImage: "exclamationmark.triangle",
                            description: Text(errorMessage)
                        )
                    } else if viewModel.inspections.isEmpty {
                        ContentUnavailableView(
                            "No Inspections Yet",
                            systemImage: "gauge.with.needle",
                            description: Text(
                                "Your meter inspections will appear here."
                            )
                        )
                    } else {
                        List(viewModel.inspections, id: \.id) { inspection in
                            HStack(alignment: .center, spacing: 12) {

                                VStack(alignment: .leading, spacing: 6) {
                                    inspectionRowContent(inspection: inspection)

                                    VideoPickerView(
                                        hasVideo: inspection.videoFilePath != nil,
                                        videoSyncStatus: inspection.videoSyncStatus
                                    ) { videoURL in
                                        try await viewModel.attachVideo(
                                            inspectionID: inspection.id,
                                            sourceURL: videoURL
                                        )
                                    }
                                    .padding(.top, 8)
                                }

                                Spacer()

                                Button {
                                    selectedInspection = inspection
                                    showInspectionDetails = true
                                } label: {
                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(.secondary)
                                        .padding(12)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .navigationTitle("Inspections")
                .navigationDestination(isPresented: $showInspectionDetails) {
                    if let selectedInspection {
                        InspectionDetailView(
                            inspection: selectedInspection,
                            videoStorageService: viewModel.videoStorageService,
                            onReplaceVideo: { videoURL in
                                try await viewModel.replaceVideo(
                                    inspectionID: selectedInspection.id,
                                    sourceURL: videoURL
                                )
                            }
                        )
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingInspectionForm = true
                    } label: {
                        Label("Add Inspection", systemImage: "plus")
                    }
                }
            }
        }
        .sheet(isPresented: $showingInspectionForm) {
            InspectionFormView(
                viewModel: viewModel,
                customerRepository: customerRepository,
                meterRepository: meterRepository
            )
        }
        .task {
            await viewModel.loadInspections()
            await backendHealthViewModel.checkHealth()
        }
        .padding(.top, 8)



    }

    @ViewBuilder
    func inspectionRowContent(inspection: Inspection) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(
                viewModel.customer(for: inspection)?.name
                ?? "Unknown Customer"
            )
            .font(.headline)

            if let meter = viewModel.meter(for: inspection) {
                Text("Meter: \(meter.meterNumber) · \(meter.meterType)")
                    .font(.subheadline)
            } else {
                Text("Meter details unavailable")
                    .font(.subheadline)
            }

            Text("Reading: \(inspection.readings.description)")
                .font(.subheadline)

            Text(inspection.inspectionDate, style: .date)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    private var healthIndicatorColor: Color {
        switch backendHealthViewModel.state {
        case .checking:
            return .orange
        case .healthy:
            return .green
        case .unavailable:
            return .red
        }
    }

    private var healthIndicatorTitle: String {
        switch backendHealthViewModel.state {
        case .checking:
            return "Checking backend..."
        case .healthy:
            return "Backend Connected"
        case .unavailable:
            return "Backend Unavailable"
        }
    }

    private var backendHealthIndicator: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(healthIndicatorColor)
                .frame(width: 8, height: 8)

            Text(healthIndicatorTitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

#Preview {
    let container = try! ModelContainer(
        for: Schema([
            InspectionEntity.self,
            CustomerEntity.self,
            MeterEntity.self
        ]),
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )

    let context = container.mainContext

    InspectionListView(
        repository: SwiftDataInspectionRepository(
            modelContext: context
        ),
        customerRepository: SwiftDataCustomerRepository(
            modelContext: context
        ),
        meterRepository: SwiftDataMeterRepository(
            modelContext: context
        ),
        syncCoordinator: PreviewSyncCoordinator(),
        backendHealthChecking: PreviewBackendHealthChecking()
    )
}

@MainActor
private struct PreviewSyncCoordinator: SyncCoordinator {
    func synchronize() async {}
}


@MainActor
private struct PreviewBackendHealthChecking: BackendHealthChecking {
    func checkHealth() async throws -> BackendHealth {
        BackendHealth(
            status: "success",
            message: "Preview backend",
            timestamp: Date()
        )
    }
}
