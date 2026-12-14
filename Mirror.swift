import Foundation
import AVFoundation
import CoreMediaIO
import CoreImage
import Network

func enableScreens() {
    var address = CMIOObjectPropertyAddress(mSelector: UInt32(kCMIOHardwarePropertyAllowScreenCaptureDevices), mScope: UInt32(kCMIOObjectPropertyScopeGlobal), mElement: 0)
    var yes: UInt32 = 1
    let status = CMIOObjectSetPropertyData(CMIOObjectID(kCMIOObjectSystemObject), &address, 0, nil, 4, &yes)
    if status != 0 { print("CoreMediaIO: \(status)") }
}

func screens() -> [AVCaptureDevice] {
    AVCaptureDevice.devices(for: .muxed).filter { $0.isConnected && ($0.modelID.lowercased().contains("idisplay") || $0.modelID.lowercased().contains("ios") || $0.modelID.lowercased().contains("iphone") || $0.localizedName.lowercased().contains("iphone") || $0.transportType == 0x75736220) }
}

final class Mirror: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    let queue = DispatchQueue(label: "screen")
    let context = CIContext()
    var session: AVCaptureSession?
    var device: AVCaptureDevice?
    var reported = ""
    func report(_ value: String) {
        if reported != value { print(value); reported = value }
    }
    var audio: AVCaptureAudioPreviewOutput?
    var lastRequest = Date()
    var jpeg: Data?
    var last = Date.distantPast

    func connect() {
        if device?.isConnected == true && session?.isRunning == true { return }
        audio?.volume = 0
        audio = nil
        session?.stopRunning()
        session = nil
        jpeg = nil
        guard let phone = screens().first else {
            report("Waiting for your iPhone. Unlock it and tap Trust if prompted.")
            return
        }
        report("iPhone connected. Waiting for the first frame…")
        do {
            let input = try AVCaptureDeviceInput(device: phone)
            let capture = AVCaptureSession()
            guard capture.canAddInput(input) else { return }
            capture.addInput(input)
            let output = AVCaptureVideoDataOutput()
            output.alwaysDiscardsLateVideoFrames = true
            output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            output.setSampleBufferDelegate(self, queue: queue)
            guard capture.canAddOutput(output) else { return }
            capture.addOutput(output)
            // Only monitor the audio carried by the same USB device.
            let preview = AVCaptureAudioPreviewOutput()
            preview.volume = 0
            if capture.canAddOutput(preview) {
                capture.addOutput(preview)
                audio = preview
            }
            device = phone
            session = capture
            capture.startRunning()
        } catch { report(error.localizedDescription) }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard Date().timeIntervalSince(last) > 0.035,
              let buffer = CMSampleBufferGetImageBuffer(sample) else { return }
        let image = CIImage(cvPixelBuffer: buffer)
        jpeg = context.jpegRepresentation(of: image, colorSpace: CGColorSpaceCreateDeviceRGB(), options: [:])
        if jpeg != nil { report("Screen connected.") }
        last = Date()
    }
}

let mirror = Mirror()
let page = try Data(contentsOf: URL(fileURLWithPath: "index.html"))
let path = "/" + UUID().uuidString + "/"
let parameters = NWParameters.tcp
parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
let server = try NWListener(using: parameters)
server.stateUpdateHandler = { state in
    if case .failed(let error) = state { print(error); exit(1) }
    if case .ready = state, let port = server.port {
        let url = "http://127.0.0.1:\(port)\(path)"
        print(url)
        fflush(stdout)
        if !CommandLine.arguments.contains("--test") {
            let open = Process()
            open.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            open.arguments = ["-a", "Google Chrome", url]
            try? open.run()
        }
    }
}
server.newConnectionHandler = { client in
    client.start(queue: mirror.queue)
    client.receive(minimumIncompleteLength: 1, maximumLength: 8192) { data, _, _, _ in
        let request = String(decoding: data ?? Data(), as: UTF8.self)
        if request.contains(" " + path) { mirror.lastRequest = Date() }
        var body = Data()
        var status = "404 Not Found"
        var type = "text/html; charset=utf-8"
        if request.hasPrefix("GET " + path + " HTTP/") {
            body = page
            status = "200 OK"
        } else if request.hasPrefix("POST " + path + "mute HTTP/") || request.hasPrefix("POST " + path + "sound HTTP/") {
            let play = request.hasPrefix("POST " + path + "sound HTTP/")
            if !play || mirror.audio?.connection(with: .audio)?.isActive == true {
                mirror.audio?.volume = play ? 1 : 0
                status = "204 No Content"
            } else { status = "503 No Audio" }
        } else if request.hasPrefix("GET " + path + "screen HTTP/") {
            type = "image/jpeg"
            if let frame = mirror.jpeg, Date().timeIntervalSince(mirror.last) < 2 {
                body = frame
                status = "200 OK"
            } else {
                type = "text/plain; charset=utf-8"
                status = "503 Waiting"
                body = Data(mirror.reported.utf8)
            }
        }
        let sound = (mirror.audio?.volume ?? 0) > 0 ? "on" : "off"
        let header = "HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\nContent-Length: \(body.count)\r\nX-Sound: \(sound)\r\nCache-Control: no-store\r\nReferrer-Policy: no-referrer\r\nContent-Security-Policy: frame-ancestors 'none'\r\nConnection: close\r\n\r\n"
        client.send(content: Data(header.utf8) + body, completion: .contentProcessed { _ in client.cancel() })
    }
}
server.start(queue: .main)
enableScreens()
Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in mirror.queue.async {
    if Date().timeIntervalSince(mirror.lastRequest) > 8 { mirror.audio?.volume = 0 }
    mirror.connect()
} }
RunLoop.main.run()
