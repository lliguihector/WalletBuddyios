//
//  Untitled.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 12/17/26.
//


import SwiftUI
import AVFoundation

/// Live camera preview that reports QR code strings.
struct QRScannerView: UIViewControllerRepresentable {
    var isActive: Bool
    var isTorchOn: Bool
    var onCodeScanned: (String) -> Void

    func makeUIViewController(context: Context) -> ScannerViewController {
        let controller = ScannerViewController()
        controller.onCodeScanned = onCodeScanned
        return controller
    }

    func updateUIViewController(_ controller: ScannerViewController, context: Context) {
        controller.onCodeScanned = onCodeScanned
        controller.setActive(isActive)
        controller.setTorch(isTorchOn && isActive)
    }
}

final class ScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {

    var onCodeScanned: ((String) -> Void)?

    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "beacon.scanner.session")
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var device: AVCaptureDevice?
    private var isConfigured = false
    private var wantsActive = true
    private var lastScan: (value: String, date: Date)?

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        view.layer.addSublayer(preview)
        previewLayer = preview

        sessionQueue.async { [weak self] in
            self?.configureSession()
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        sessionQueue.async { [weak self] in
            guard let self, self.isConfigured, self.wantsActive, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    // MARK: Session

    private func configureSession() {
        guard !isConfigured else { return }

        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return }

        session.beginConfiguration()
        session.addInput(input)

        let output = AVCaptureMetadataOutput()
        if session.canAddOutput(output) {
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: .main)
            output.metadataObjectTypes = [.qr]
        }
        session.commitConfiguration()

        self.device = device
        isConfigured = true

        if wantsActive {
            session.startRunning()
        }
    }

    /// Pause or resume the camera (paused while a beacon is being claimed).
    func setActive(_ active: Bool) {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.wantsActive = active
            guard self.isConfigured else { return }

            if active && !self.session.isRunning {
                self.session.startRunning()
            } else if !active && self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }

    func setTorch(_ on: Bool) {
        sessionQueue.async { [weak self] in
            guard let device = self?.device, device.hasTorch else { return }
            do {
                try device.lockForConfiguration()
                device.torchMode = on ? .on : .off
                device.unlockForConfiguration()
            } catch {
                // Torch is a convenience; ignore failures
            }
        }
    }

    // MARK: Delegate

    func metadataOutput(_ output: AVCaptureMetadataOutput,
                        didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let value = object.stringValue else { return }

        // Ignore the same code seen again within 2 seconds
        if let last = lastScan, last.value == value, Date().timeIntervalSince(last.date) < 2 {
            return
        }
        lastScan = (value, Date())
        onCodeScanned?(value)
    }
}
