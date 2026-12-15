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
    AVCaptureDevice.devices(for: .muxed).filter { $0.isConnected && ($0.localizedName == "diego_dev" || $0.modelID.lowercased().contains("ios") || $0.modelID.lowercased().contains("iphone") || $0.localizedName.lowercased().contains("iphone") || $0.transportType == 0x75736220) }
}

final class Mirror: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, AVCaptureAudioDataOutputSampleBufferDelegate {
    let queue = DispatchQueue(label: "screen")
    let context = CIContext()
    var session: AVCaptureSession?
    var device: AVCaptureDevice?
    var reported = ""
    func report(_ value: String) {
        if reported != value { print(value); reported = value }
    }
    var audio: AVCaptureAudioDataOutput?
    var packets: [(Int, Data)] = []
    var sequence = 0
    var lastRequest = Date()
    var jpeg: Data?
    var last = Date.distantPast

    func connect() {
        if device?.isConnected == true && session?.isRunning == true { return }
        packets.removeAll()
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
            let pcm = AVCaptureAudioDataOutput()
            pcm.audioSettings = [AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: 48000, AVNumberOfChannelsKey: 1,
                AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false,
                AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false]
            if capture.canAddOutput(pcm) {
                capture.addOutput(pcm)
                pcm.setSampleBufferDelegate(self, queue: queue)
                audio = pcm
            }
            device = phone
            session = capture
            capture.startRunning()
        } catch { report(error.localizedDescription) }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer, from connection: AVCaptureConnection) {
        if output is AVCaptureAudioDataOutput {
            guard output === audio, let block = CMSampleBufferGetDataBuffer(sample) else { return }
            let count = CMBlockBufferGetDataLength(block)
            guard count > 0, count % 2 == 0 else { return }
            var data = Data(count: count)
            let result = data.withUnsafeMutableBytes { bytes in
                CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: count, destination: bytes.baseAddress!)
            }
            guard result == noErr else { return }
            sequence += 1
            packets.append((sequence, data))
            while packets.count > 16 { packets.removeFirst() }
            return
        }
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
            // Prefer Microsoft Edge; if it isn't installed, `open` fails and the default browser is used.
            for arguments in [["-a", "Microsoft Edge", url], [url]] {
                let open = Process()
                open.executableURL = URL(fileURLWithPath: "/usr/bin/open")
                open.arguments = arguments
                open.standardError = FileHandle.nullDevice
                guard (try? open.run()) != nil else { continue }
                open.waitUntilExit()
                if open.terminationStatus == 0 { break }
            }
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
        } else if request.hasPrefix("GET " + path + "audio/") {
            type = "application/octet-stream"
            let tail = request.dropFirst(("GET " + path + "audio/").count)
            if let after = Int(tail.prefix(while: { $0.isNumber })),
               mirror.audio?.connection(with: .audio)?.isActive == true {
                for (id, packet) in mirror.packets where id > after && (after != 0 || id == mirror.sequence) {
                    body.append(packet)
                }
                status = "200 OK"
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
        let header = "HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\nContent-Length: \(body.count)\r\nX-Sequence: \(mirror.sequence)\r\nCache-Control: no-store\r\nReferrer-Policy: no-referrer\r\nContent-Security-Policy: frame-ancestors 'none'\r\nConnection: close\r\n\r\n"
        client.send(content: Data(header.utf8) + body, completion: .contentProcessed { _ in client.cancel() })
    }
}
server.start(queue: .main)
enableScreens()
Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in mirror.queue.async {
    // iOS routes its audio to the Mac while the capture is open, so close it once the page is gone.
    if Date().timeIntervalSince(mirror.lastRequest) > 8 {
        if mirror.session != nil {
            mirror.session?.stopRunning()
            mirror.session = nil
            mirror.audio = nil
            mirror.jpeg = nil
            mirror.packets.removeAll()
            mirror.report("Page closed. Capture paused, iPhone audio is back on the phone.")
        }
    } else { mirror.connect() }
} }
RunLoop.main.run()
