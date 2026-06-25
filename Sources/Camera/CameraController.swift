import AVFoundation
import CoreImage
import UIKit

/// Thin AVFoundation wrapper: configures a photo session and captures stills.
/// Publishes the most recent captured image as a CGImage for the pipeline.
@MainActor
final class CameraController: NSObject, ObservableObject {
    enum Status { case unconfigured, ready, denied, failed }

    @Published private(set) var status: Status = .unconfigured

    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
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

    private func configureSession() {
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
        try await withCheckedThrowingContinuation { continuation in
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
        Task { @MainActor in
            defer { captureContinuation = nil }
            if let error {
                captureContinuation?.resume(throwing: error)
                return
            }
            guard let data = photo.fileDataRepresentation(),
                  let image = UIImage(data: data)?.cgImage else {
                captureContinuation?.resume(throwing: CaptureError.noImage)
                return
            }
            captureContinuation?.resume(returning: image)
        }
    }
}

enum CaptureError: Error { case noImage }
