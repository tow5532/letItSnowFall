import Foundation

/// 저작권이 끝난 전통 캐롤 멜로디. 음은 MIDI 번호(nil은 쉼표), 길이는 박.
public struct Carol {
    public let title: String
    public let bpm: Double
    public let notes: [(Int?, Double)]
}

public enum Carols {
    // 음 이름 → MIDI (C4 = 60)
    private static let B3 = 59
    private static let C4 = 60, D4 = 62, E4 = 64, F4 = 65, Fs4 = 66, G4 = 67, A4 = 69, B4 = 71
    private static let C5 = 72, D5 = 74, E5 = 76, F5 = 77

    public static let all: [Carol] = [
        Carol(title: "징글벨", bpm: 190, notes: {
            let a: [(Int?, Double)] = [(E4, 1), (E4, 1), (E4, 2), (E4, 1), (E4, 1), (E4, 2), (E4, 1), (G4, 1), (C4, 1.5), (D4, 0.5), (E4, 4),
                                       (F4, 1), (F4, 1), (F4, 1.5), (F4, 0.5), (F4, 1), (E4, 1), (E4, 1), (E4, 0.5), (E4, 0.5)]
            return a + [(E4, 1), (D4, 1), (D4, 1), (E4, 1), (D4, 2), (G4, 2)]
                + a + [(G4, 1), (G4, 1), (F4, 1), (D4, 1), (C4, 4)]
        }()),
        Carol(title: "고요한 밤 거룩한 밤", bpm: 96, notes: [
            (G4, 1.5), (A4, 0.5), (G4, 1), (E4, 3), (G4, 1.5), (A4, 0.5), (G4, 1), (E4, 3),
            (D5, 2), (D5, 1), (B4, 3), (C5, 2), (C5, 1), (G4, 3),
            (A4, 2), (A4, 1), (C5, 1.5), (B4, 0.5), (A4, 1), (G4, 1.5), (A4, 0.5), (G4, 1), (E4, 3),
            (A4, 2), (A4, 1), (C5, 1.5), (B4, 0.5), (A4, 1), (G4, 1.5), (A4, 0.5), (G4, 1), (E4, 3),
            (D5, 2), (D5, 1), (F5, 1.5), (D5, 0.5), (B4, 1), (C5, 3), (E5, 3),
            (C5, 1), (G4, 1), (E4, 1), (G4, 1.5), (F4, 0.5), (D4, 1), (C4, 6),
        ]),
        Carol(title: "위 위시 유 어 메리 크리스마스", bpm: 150, notes: [
            (D4, 1), (G4, 1), (G4, 0.5), (A4, 0.5), (G4, 0.5), (Fs4, 0.5), (E4, 1), (E4, 1),
            (E4, 1), (A4, 1), (A4, 0.5), (B4, 0.5), (A4, 0.5), (G4, 0.5), (Fs4, 1), (D4, 1),
            (D4, 1), (B4, 1), (B4, 0.5), (C5, 0.5), (B4, 0.5), (A4, 0.5), (G4, 1), (E4, 1),
            (D4, 0.5), (D4, 0.5), (E4, 1), (A4, 1), (Fs4, 1), (G4, 3),
        ]),
        Carol(title: "덱 더 홀스", bpm: 150, notes: {
            let line: [(Int?, Double)] = [(G4, 1.5), (F4, 0.5), (E4, 1), (D4, 1), (C4, 1), (D4, 1), (E4, 1), (C4, 1),
                                          (D4, 0.5), (E4, 0.5), (F4, 0.5), (D4, 0.5), (E4, 1.5), (D4, 0.5), (C4, 1), (B3, 1), (C4, 2)]
            return line + line + [(D4, 1.5), (E4, 0.5), (F4, 1), (D4, 1), (E4, 1.5), (F4, 0.5), (G4, 1), (D4, 1),
                                  (E4, 0.5), (F4, 0.5), (G4, 1), (A4, 0.5), (B4, 0.5), (C5, 1), (B4, 1), (A4, 1), (G4, 2)] + line
        }()),
        Carol(title: "기쁘다 구주 오셨네", bpm: 110, notes: [
            (C5, 1), (B4, 0.75), (A4, 0.25), (G4, 1.5), (F4, 0.5), (E4, 1), (D4, 1), (C4, 1.5),
            (G4, 0.5), (A4, 1.5), (A4, 0.5), (B4, 1.5), (B4, 0.5), (C5, 3),
            (C5, 0.5), (C5, 0.5), (B4, 0.5), (A4, 0.5), (G4, 0.5), (G4, 0.75), (F4, 0.25), (E4, 0.5),
            (C5, 0.5), (C5, 0.5), (B4, 0.5), (A4, 0.5), (G4, 0.5), (G4, 0.75), (F4, 0.25), (E4, 0.5),
            (E4, 0.5), (E4, 0.5), (E4, 0.5), (E4, 0.5), (E4, 0.25), (F4, 0.25), (G4, 1.5), (F4, 0.25), (E4, 0.25),
            (D4, 0.5), (D4, 0.5), (D4, 0.5), (D4, 0.25), (E4, 0.25), (F4, 1.5), (E4, 0.25), (D4, 0.25),
            (C4, 0.5), (C5, 1), (A4, 0.5), (G4, 0.75), (F4, 0.25), (E4, 0.5), (F4, 0.5), (E4, 1), (D4, 1), (C4, 2),
        ]),
    ]

    /// 오르골 같은 음색으로 멜로디를 합성한다. 한 옥타브 올려 맑게 울리고, 음은 박 길이와 상관없이 잔향을 남긴다.
    public static func render(_ carol: Carol, sampleRate: Double = 44_100) -> [Float] {
        let secPerBeat = 60 / carol.bpm
        var events: [(start: Double, freq: Double)] = []
        var t = 0.0
        for (note, beats) in carol.notes {
            if let note { events.append((t, 440 * pow(2, Double(note + 12 - 69) / 12))) }
            t += beats * secPerBeat
        }
        let ring = 2.0
        var out = [Float](repeating: 0, count: Int((t + ring) * sampleRate))
        for e in events {
            let start = Int(e.start * sampleRate)
            let w = 2 * Double.pi * e.freq
            for i in 0..<min(Int(ring * sampleRate), out.count - start) {
                let x = Double(i) / sampleRate
                let attack = min(1, x / 0.004)
                let s = 0.62 * sin(w * x) * exp(-x * 3)
                    + 0.22 * sin(2 * w * x) * exp(-x * 5)
                    + 0.10 * sin(3 * w * x) * exp(-x * 8)
                    + 0.06 * sin(4.2 * w * x) * exp(-x * 12)
                out[start + i] += Float(s * attack * 0.22)
            }
        }
        return out
    }
}
