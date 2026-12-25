import AVFoundation

extension AVAudioPCMBuffer {
    static func mono(_ samples: [Float], format: AVAudioFormat?) -> AVAudioPCMBuffer? {
        guard let format,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else {
            return nil
        }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        channel.update(from: samples, count: samples.count)
        return buffer
    }
}
