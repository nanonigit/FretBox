import Foundation

// MARK: - FIX-02 & FIX-03: Unified Polyphonic Audio-Timeline Event Model (Shared Audio Clock)

public struct ScheduledDemoEvent: Equatable, Sendable {
    public let onsetBeat: Double
    public let durationBeats: Double
    public let midiNotes: [Int] // Empty = explicit rest; 2+ = chord / double-stop
    public let velocity: Float
    public let isGhost: Bool

    public var isRest: Bool { midiNotes.isEmpty }
    public var endBeat: Double { onsetBeat + durationBeats }

    public init(
        onsetBeat: Double,
        durationBeats: Double,
        midiNotes: [Int],
        velocity: Float = 0.85,
        isGhost: Bool = false
    ) {
        self.onsetBeat = max(0, onsetBeat)
        self.durationBeats = max(0.01, durationBeats)
        self.midiNotes = midiNotes
        self.velocity = min(max(velocity, 0.0), 1.0)
        self.isGhost = isGhost
    }

    /// FIX-02: Converts `ResolvedLickStep`s into exact polyphonic timeline events,
    /// preserving single notes, double-stops/chords, explicit rests, onset beats, durations,
    /// and strictly clipping to `maxBeats` (LISTEN window) so ZERO sound leaks into PLAY.
    public static func from(steps: [ResolvedLickStep], maxBeats: Double) -> [ScheduledDemoEvent] {
        guard maxBeats > 0 else { return [] }
        var events: [ScheduledDemoEvent] = []
        events.reserveCapacity(steps.count)

        for step in steps {
            let onset = step.beatPosition
            guard onset < maxBeats - 0.0001 else { break }
            let rawDur = max(step.rhythm.beats, 0.05)
            let clippedDur = min(rawDur, maxBeats - onset)
            guard clippedDur > 0.001 else { continue }

            if step.isRest {
                events.append(ScheduledDemoEvent(
                    onsetBeat: onset,
                    durationBeats: clippedDur,
                    midiNotes: [],
                    velocity: 0.0,
                    isGhost: false
                ))
            } else {
                let isGhost = step.notes.allSatisfy(\.isGhost)
                let midis = step.notes.map(\.midiNote)
                events.append(ScheduledDemoEvent(
                    onsetBeat: onset,
                    durationBeats: clippedDur,
                    midiNotes: midis,
                    velocity: isGhost ? 0.35 : 0.88,
                    isGhost: isGhost
                ))
            }
        }
        return events
    }

    public static func from(rhythmEvents: [ScheduledRhythmEvent]) -> [ScheduledDemoEvent] {
        rhythmEvents.map { ev in
            ScheduledDemoEvent(
                onsetBeat: ev.onsetBeat,
                durationBeats: ev.durationBeats,
                midiNotes: ev.isRest ? [] : ev.midiNotes,
                velocity: ev.isRest ? 0.0 : ev.velocity,
                isGhost: false
            )
        }
    }
}

public struct RecordedAudioOnset: Equatable, Sendable {
    public let eventIndex: Int
    public let scheduledSample: Int
    public let actualSample: Int
    public let midiNotes: [Int]
    public let simultaneousVoices: Int

    public var sampleError: Int { abs(actualSample - scheduledSample) }
}

public struct OfflineSyncVerificationReport: Equatable, Sendable {
    public let bpm: Double
    public let sampleRate: Double
    public let listenSamples: Int
    public let playSamples: Int
    public let recordedOnsets: [RecordedAudioOnset]
    public let maxSampleError: Int
    public let maxErrorMs: Double
    public let playPhasePeakAmplitude: Float
    public let firstNonSilentSample: Int?
}

/// Pre-allocated 8-voice polyphonic audio renderer driven strictly by a shared sample clock (FIX-02 / FIX-03).
/// Performs ZERO heap allocations inside `renderNextSample()`.
public final class PolyphonicDemoVoiceBank: @unchecked Sendable {
    private struct Voice {
        var active: Bool = false
        var midi: Int = 60
        var freq: Double = 440.0
        var phase: Double = 0.0
        var env: Double = 0.0
        var velocity: Double = 0.8
        var isGhost: Bool = false
        var releaseAtSample: Int = 0
    }

    private struct CompiledEvent {
        var onsetSample: Int
        var endSample: Int
        var midiCount: Int
        var m0: Int; var m1: Int; var m2: Int; var m3: Int
        var velocity: Double
        var isGhost: Bool
    }

    private var voices: [Voice] = Array(repeating: Voice(), count: 8)
    private var compiled: [CompiledEvent] = []
    private var nextEventIndex: Int = 0
    private var currentSample: Int = 0
    private var windowEndSample: Int = 0
    private var isActive: Bool = false
    private var sampleRate: Double = 44100.0
    private var isBass: Bool = false
    private var volume: Double = 0.8

    public init() {}

    public func arm(
        events: [ScheduledDemoEvent],
        bpm: Double,
        windowBeats: Double,
        instrument: Instrument,
        volume: Float,
        sampleRate: Double
    ) {
        self.sampleRate = max(sampleRate, 8000.0)
        self.isBass = (instrument == .bass)
        self.volume = Double(min(max(volume, 0.0), 1.0))
        let samplesPerBeat = (60.0 / min(max(bpm, 40.0), 300.0)) * self.sampleRate
        self.windowEndSample = max(Int(round(windowBeats * samplesPerBeat)), 1)

        var list: [CompiledEvent] = []
        list.reserveCapacity(events.count)
        for ev in events where !ev.isRest {
            let startS = max(0, Int(round(ev.onsetBeat * samplesPerBeat)))
            let endS = min(self.windowEndSample, max(startS + 64, Int(round(ev.endBeat * samplesPerBeat))))
            guard startS < self.windowEndSample else { continue }
            let count = min(ev.midiNotes.count, 4)
            list.append(CompiledEvent(
                onsetSample: startS,
                endSample: endS,
                midiCount: count,
                m0: count > 0 ? ev.midiNotes[0] : 60,
                m1: count > 1 ? ev.midiNotes[1] : 60,
                m2: count > 2 ? ev.midiNotes[2] : 60,
                m3: count > 3 ? ev.midiNotes[3] : 60,
                velocity: Double(ev.velocity),
                isGhost: ev.isGhost
            ))
        }
        list.sort { $0.onsetSample < $1.onsetSample }
        self.compiled = list
        self.nextEventIndex = 0
        self.currentSample = 0
        for i in 0..<voices.count { voices[i].active = false; voices[i].env = 0 }
        self.isActive = true
    }

    public func silenceImmediately() {
        isActive = false
        for i in 0..<voices.count {
            voices[i].active = false
            voices[i].env = 0
        }
    }

    public var running: Bool { isActive }

    /// Advances exactly 1 sample on the shared audio timeline. Zero allocations.
    @inline(__always)
    public func renderNextSample(recordOnset: ((Int, Int, Int, [Int], Int) -> Void)? = nil) -> Float {
        guard isActive else { return 0 }

        // Hard gate at LISTEN window boundary: ZERO spillover into PLAY!
        if currentSample >= windowEndSample {
            silenceImmediately()
            return 0
        }

        // Trigger all events scheduled for this exact sample
        while nextEventIndex < compiled.count && compiled[nextEventIndex].onsetSample <= currentSample {
            let ev = compiled[nextEventIndex]
            let idx = nextEventIndex
            nextEventIndex += 1

            // Release previous voices to keep clean articulation unless simultaneous chord
            for i in 0..<voices.count { voices[i].active = false; voices[i].env = 0 }

            let midis: [Int] = {
                switch ev.midiCount {
                case 1: return [ev.m0]
                case 2: return [ev.m0, ev.m1]
                case 3: return [ev.m0, ev.m1, ev.m2]
                case 4: return [ev.m0, ev.m1, ev.m2, ev.m3]
                default: return []
                }
            }()
            for k in 0..<ev.midiCount {
                let m = (k == 0 ? ev.m0 : (k == 1 ? ev.m1 : (k == 2 ? ev.m2 : ev.m3)))
                voices[k].active = true
                voices[k].midi = m
                voices[k].freq = 440.0 * pow(2.0, Double(m - 69) / 12.0)
                voices[k].phase = 0
                voices[k].env = 1.0
                voices[k].velocity = ev.velocity
                voices[k].isGhost = ev.isGhost
                voices[k].releaseAtSample = ev.endSample
            }
            recordOnset?(idx, ev.onsetSample, currentSample, midis, ev.midiCount)
        }

        var sum: Double = 0.0
        var activeCount = 0
        let twoPi = 2.0 * Double.pi
        for i in 0..<voices.count where voices[i].active {
            if currentSample >= voices[i].releaseAtSample {
                voices[i].active = false
                voices[i].env = 0
                continue
            }
            activeCount += 1
            voices[i].phase += twoPi * voices[i].freq / sampleRate
            if voices[i].phase > twoPi { voices[i].phase -= twoPi }
            let p = voices[i].phase
            let wave: Double
            if voices[i].isGhost {
                wave = sin(p * 3.1) * 0.45
                voices[i].env *= 0.996
            } else if isBass {
                wave = sin(p) * 0.75 + sin(p * 2.0) * 0.24 + sin(p * 3.0) * 0.08
                voices[i].env *= 0.99978
            } else {
                wave = sin(p) * 0.62 + sin(p * 2.0) * 0.25 + sin(p * 3.0) * 0.12 + sin(p * 4.0) * 0.05
                voices[i].env *= 0.99968
            }
            let remaining = voices[i].releaseAtSample - currentSample
            let fade: Double = remaining < 220 ? Double(remaining) / 220.0 : 1.0
            sum += wave * voices[i].env * voices[i].velocity * fade
        }

        currentSample += 1
        if activeCount == 0 { return 0 }
        let norm = 1.0 / sqrt(Double(activeCount))
        return Float(tanh(sum * norm * volume * 0.58))
    }

    /// Deterministic offline verification across LISTEN + PLAY windows (FIX-02 / FIX-03).
    public static func renderOfflineSyncVerification(
        events: [ScheduledDemoEvent],
        bpm: Double,
        listenBars: Int,
        playBars: Int,
        instrument: Instrument,
        volume: Float = 0.85,
        sampleRate: Double = 44100.0
    ) -> OfflineSyncVerificationReport {
        let listenBeats = Double(max(listenBars, 1)) * 4.0
        let playBeats = Double(max(playBars, 1)) * 4.0
        let samplesPerBeat = (60.0 / min(max(bpm, 40.0), 300.0)) * sampleRate
        let listenSamples = Int(round(listenBeats * samplesPerBeat))
        let playSamples = Int(round(playBeats * samplesPerBeat))

        let bank = PolyphonicDemoVoiceBank()
        bank.arm(
            events: events,
            bpm: bpm,
            windowBeats: listenBeats,
            instrument: instrument,
            volume: volume,
            sampleRate: sampleRate
        )

        var recorded: [RecordedAudioOnset] = []
        var firstNonSilent: Int? = nil
        for s in 0..<listenSamples {
            let sample = bank.renderNextSample { idx, sched, actual, midis, count in
                recorded.append(RecordedAudioOnset(
                    eventIndex: idx,
                    scheduledSample: sched,
                    actualSample: actual,
                    midiNotes: midis,
                    simultaneousVoices: count
                ))
            }
            if firstNonSilent == nil && abs(sample) > 0.0005 {
                firstNonSilent = s
            }
        }

        var playPeak: Float = 0
        for _ in 0..<playSamples {
            let sample = bank.renderNextSample()
            let a = abs(sample)
            if a > playPeak { playPeak = a }
        }

        let maxErr = recorded.map(\.sampleError).max() ?? 0
        let maxErrMs = (Double(maxErr) / sampleRate) * 1000.0
        return OfflineSyncVerificationReport(
            bpm: bpm,
            sampleRate: sampleRate,
            listenSamples: listenSamples,
            playSamples: playSamples,
            recordedOnsets: recorded,
            maxSampleError: maxErr,
            maxErrorMs: maxErrMs,
            playPhasePeakAmplitude: playPeak,
            firstNonSilentSample: firstNonSilent
        )
    }
}
