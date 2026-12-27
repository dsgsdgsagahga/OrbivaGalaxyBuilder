import AVFoundation

// The audio session can take a while to activate on a newly connected route.
actor Soundtrack {
    private var player: AVAudioPlayer?
    func setPlaying(_ active: Bool) {
        guard active else { player?.pause(); return }
        if player == nil, let url = Bundle.main.url(forResource:"Sidereal",withExtension:"m4a") {
            try? AVAudioSession.sharedInstance().setCategory(.ambient,mode:.default)
            player = try? AVAudioPlayer(contentsOf:url)
            player?.numberOfLoops = -1
            player?.volume = 0.52
        }
        player?.play()
    }
}
