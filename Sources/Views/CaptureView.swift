import SwiftData
import SwiftUI

/// Guided camera capture for the Phase 1 centering flow.
struct CaptureView: View {
    @StateObject private var camera = CameraController()
    @StateObject private var scan = ScanModel()
    @State private var showingResult = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ZStack {
            switch camera.status {
            case .ready:
                cameraUI
            case .denied:
                message("Camera access is needed to scan cards. Enable it in Settings.")
            case .failed:
                message("Couldn't start the camera.")
            case .unconfigured:
                ProgressView()
            }
        }
        .task { await camera.configure() }
        .onDisappear { camera.stop() }
        .onChange(of: scan.step) { _, step in
            if step == .done, scan.result != nil {
                persistScan()
                showingResult = true
            }
        }
        .navigationDestination(isPresented: $showingResult) {
            if let result = scan.result {
                CenteringResultView(result: result, front: scan.rectifiedFront) {
                    scan.reset()
                    dismiss()
                }
            }
        }
    }

    private var cameraUI: some View {
        ZStack {
            CameraPreview(session: camera.session)
                .ignoresSafeArea()
            CardGuideOverlay()

            VStack {
                Text(promptText)
                    .font(.headline)
                    .padding(8)
                    .background(.black.opacity(0.5), in: Capsule())
                    .foregroundStyle(.white)
                    .padding(.top, 12)

                Spacer()

                if let status = scan.statusMessage {
                    Text(status)
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .padding(10)
                        .background(.red.opacity(0.8), in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                }

                captureControls
                    .padding(.bottom, 28)
            }

            if scan.isProcessing {
                Color.black.opacity(0.4).ignoresSafeArea()
                ProgressView("Analyzing…").tint(.white).foregroundStyle(.white)
            }
        }
        .overlay(alignment: .topLeading) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(10)
                    .background(.black.opacity(0.4), in: Circle())
            }
            .padding(.leading, 16)
            .padding(.top, 8)
        }
    }

    private var captureControls: some View {
        HStack(spacing: 40) {
            if scan.step == .back {
                Button("Skip back") { scan.finishFrontOnly() }
                    .foregroundStyle(.white)
            }

            Button {
                Task { await capture() }
            } label: {
                Circle()
                    .fill(Color.mintGreen)
                    .frame(width: 72, height: 72)
                    .overlay(Circle().stroke(.white.opacity(0.9), lineWidth: 4).padding(-6))
            }
            .disabled(scan.isProcessing)
        }
    }

    private var promptText: String {
        switch scan.step {
        case .front: return "Align the FRONT inside the guide"
        case .back: return "Now the BACK"
        case .done: return ""
        }
    }

    private func capture() async {
        do {
            let image = try await camera.capturePhoto()
            _ = await scan.process(image)
        } catch {
            scan.statusMessage = "Capture failed. Try again."
        }
    }

    /// Write the scan's images + crops to disk and insert its metadata record.
    private func persistScan() {
        guard let result = scan.result, let front = scan.rectifiedFront else { return }
        do {
            try ScanStore.save(id: scan.scanId, front: front, back: scan.rectifiedBack)
            let record = ScanRecord(
                id: scan.scanId,
                cardClass: result.front.cardClass,
                frontSplit: result.front.split,
                backSplit: result.back?.split,
                centeringGrade: result.grade,
                isHalfPointCandidate: result.isHalfPointCandidate,
                hasBack: scan.rectifiedBack != nil
            )
            modelContext.insert(record)
        } catch {
            scan.statusMessage = "Saved the grade, but couldn't store images: \(error.localizedDescription)"
        }
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .multilineTextAlignment(.center)
            .foregroundStyle(.secondary)
            .padding(40)
    }
}
