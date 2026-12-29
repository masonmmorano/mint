import AVFoundation
import CoreImage

/// Thin AVFoundation wrapper: configures a photo session and captures stills.
/// Publishes the most recent captured image as a CGImage for the pipeline.
@MainActor
final class CameraController: NSObject, ObservableObject {
    enum Status { case unconfigured, ready, denied, failed }

    @Published private(set) var status: Status = .unconfigured

    // Session objects are only mutated on `sessionQueue`.
    nonisolated(unsafe) let session = AVCaptureSession()
    nonisolated(unsafe) private let photoOutput = AVCapturePhotoOutput()
    nonisolated private static let imageContext = CIContext()
    private let sessionQueue = DispatchQueue(label: "mint.camera.session")
    private var captureContinuation: CheckedContinuation<CGImage, Error>?

    func configure() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: break
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            if !granted { status = .denied; return }
        default:
            status = .denied; return
        }

        await withCheckedContinuation { continuation in
            sessionQueue.async { [weak self] in
                self?.configureSession()
                continuation.resume()
            }
        }
    }

    nonisolated private func configureSession() {
        // Already set up (view reappeared): just resume.
        if !session.inputs.isEmpty {
            if !session.isRunning { session.startRunning() }
            Task { @MainActor in self.status = .ready }
            return
        }

        session.beginConfiguration()
        session.sessionPreset = .photo

        guard
            let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
            let input = try? AVCaptureDeviceInput(device: device),
            session.canAddInput(input),
            session.canAddOutput(photoOutput)
        else {
            session.commitConfiguration()
            Task { @MainActor in self.status = .failed }
            return
        }

        session.addInput(input)
        session.addOutput(photoOutput)
        // App is portrait-only; tag stills as portrait so orientation can be baked in.
        if let connection = photoOutput.connection(with: .video),
           connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90
        }
        session.commitConfiguration()
        session.startRunning()
        Task { @MainActor in self.status = .ready }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            self?.session.stopRunning()
        }
    }

    /// Capture a single still and return it as a CGImage.
    func capturePhoto() async throws -> CGImage {
        guard captureContinuation == nil else { throw CaptureError.busy }
        return try await withCheckedThrowingContinuation { continuation in
            self.captureContinuation = continuation
            let settings = AVCapturePhotoSettings()
            sessionQueue.async { [weak self] in
                guard let self else { return }
                self.photoOutput.capturePhoto(with: settings, delegate: self)
            }
        }
    }
}

extension CameraController: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput,
                                 didFinishProcessingPhoto photo: AVCapturePhoto,
                                 error: Error?) {
        let result: Result<CGImage, Error>
        if let error {
            result = .failure(error)
        } else if let data = photo.fileDataRepresentation(), let image = Self.uprightImage(from: data) {
            result = .success(image)
        } else {
            result = .failure(CaptureError.noImage)
        }
        Task { @MainActor in
            captureContinuation?.resume(with: result)
            captureContinuation = nil
        }
    }

    /// Decode a photo with its EXIF orientation applied to the pixels.
    nonisolated static func uprightImage(from data: Data) -> CGImage? {
        guard let image = CIImage(data: data, options: [.applyOrientationProperty: true]) else { return nil }
        return imageContext.createCGImage(image, from: image.extent)
    }
}

enum CaptureError: Error { case noImage, busy }
