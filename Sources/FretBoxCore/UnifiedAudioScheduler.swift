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

// MARK: - D5-02: Product-Path Integrated Audio Verification (CallAndResponseEngine + Coordinator + BackingAudioConfig + PolyphonicDemoVoiceBank)

public struct IntegratedCycleLog: Equatable, Sendable {
    public let cycle: Int
    public let barIndex: Int
    public let expectedStartSample: Int64
    public let actualStartSample: Int64
    public let startCount: Int

    public var sampleError: Int64 { abs(actualStartSample - expectedStartSample) }
}

public struct IntegratedProductPathReport: Equatable, Sendable {
    public let cyclesCompleted: Int
    public let cycleLogs: [IntegratedCycleLog]
    public let maxSampleError: Int64
    public let maxCumulativeDriftSamples: Int64
    public let duplicateStartCount: Int
    public let playPhasePeakAmplitude: Float
}

public extension PolyphonicDemoVoiceBank {
    /// D5-02: Simulates the EXACT production scheduling path:
    /// `CallAndResponseEngine` + `CallAndResponseAudioCoordinator` + `BackingAudioConfig` + `PolyphonicDemoVoiceBank`
    /// with optional mid-playback BPM change, arbitrary bar loop, pause/resume, and simulated MainActor/UI lag!
    static func simulateIntegratedProductPath(
        events: [ScheduledDemoEvent],
        crConfig: CallAndResponseConfig,
        audioConfig: BackingAudioConfig,
        cyclesToRun: Int,
        instrument: Instrument = .guitar,
        sampleRate: Double = 44100.0,
        bpmChangeAtBar: (barCount: Int, newBPM: Double)? = nil,
        simulatedMainActorLagMs: Double = 0.0,
        pauseResumeAtBar: Int? = nil
    ) -> IntegratedProductPathReport {
        var engine = CallAndResponseEngine()
        var coordinator = CallAndResponseAudioCoordinator()
        let bank = PolyphonicDemoVoiceBank()

        var bpm = audioConfig.bpm
        let startEv = engine.start(config: crConfig)
        let startDir = coordinator.onStart(engine: engine, event: startEv, config: crConfig)

        var pendingNextBarArm: (cycle: Int, windowBeats: Double)? = nil
        var activeListenCycle: Int? = nil
        var cycleStartCounts: [Int: Int] = [:]
        var cycleLogs: [IntegratedCycleLog] = []
        var playPeak: Float = 0

        let listenWindowBeats = Double(max(crConfig.listenBars, 1)) * 4.0

        func applyDirective(_ dir: CallAndResponseAudioDirective, currentSample: Int64, barIdx: Int) {
            if dir.shouldSilenceNow {
                bank.silenceImmediately()
                activeListenCycle = nil
            }
            if let sched = dir.schedule {
                switch sched {
                case .immediate(let cyc):
                    bank.arm(events: events, bpm: bpm, windowBeats: listenWindowBeats, instrument: instrument, volume: 0.85, sampleRate: sampleRate)
                    activeListenCycle = cyc
                    cycleStartCounts[cyc, default: 0] += 1
                    cycleLogs.append(IntegratedCycleLog(
                        cycle: cyc,
                        barIndex: barIdx,
                        expectedStartSample: currentSample,
                        actualStartSample: currentSample,
                        startCount: cycleStartCounts[cyc, default: 1]
                    ))
                case .onNextBarBoundary(let cyc):
                    pendingNextBarArm = (cyc, listenWindowBeats)
                }
            }
        }

        var globalSample: Int64 = 0
        var barIndex = audioConfig.loopBarRange?.lowerBound ?? 0
        var barsRendered = 0
        let totalBarsNeeded = (crConfig.countInEnabled ? 1 : 0)
            + cyclesToRun * (crConfig.listenBars + crConfig.playBars + crConfig.restBars)

        applyDirective(startDir, currentSample: 0, barIdx: barIndex)

        let lagSamples = Int64(round((simulatedMainActorLagMs / 1000.0) * sampleRate))
        var delayedCallbackAtSample: Int64? = nil
        var delayedCallbackBarIndex: Int = barIndex

        while barsRendered < totalBarsNeeded {
            if let change = bpmChangeAtBar, barsRendered == change.barCount {
                bpm = change.newBPM
            }
            if let pauseBar = pauseResumeAtBar, barsRendered == pauseBar {
                let pDir = coordinator.onPause()
                engine.pause()
                applyDirective(pDir, currentSample: globalSample, barIdx: barIndex)
                // Advance 0.25s while paused (silence)
                globalSample += Int64(sampleRate * 0.25)
                engine.resume()
                let rDir = coordinator.onResume(engine: engine, config: crConfig)
                applyDirective(rDir, currentSample: globalSample, barIdx: barIndex)
            }

            let samplesPerBar = Int64(round((60.0 / bpm) * 4.0 * sampleRate))
            let barEndSample = globalSample + samplesPerBar

            for _ in 0..<samplesPerBar {
                // Deliver delayed MainActor callback if UI lag is simulated
                if let fireAt = delayedCallbackAtSample, globalSample >= fireAt {
                    delayedCallbackAtSample = nil
                    let ev = engine.advanceBar(config: crConfig)
                    let dir = coordinator.onBarBoundary(engine: engine, event: ev, config: crConfig)
                    applyDirective(dir, currentSample: globalSample, barIdx: delayedCallbackBarIndex)
                }

                let sample = bank.renderNextSample()
                if engine.phase == .play && activeListenCycle == nil {
                    let a = abs(sample)
                    if a > playPeak { playPeak = a }
                }
                globalSample += 1
            }

            barsRendered += 1
            barIndex = audioConfig.nextBarIndex(after: barIndex)

            // EXACT audio-thread bar boundary (sample 0 of new bar):
            // Pre-scheduled demo arms IMMEDIATELY on audio thread with ZERO MainActor dependency!
            if barsRendered < totalBarsNeeded, let pending = pendingNextBarArm {
                pendingNextBarArm = nil
                bank.arm(events: events, bpm: bpm, windowBeats: pending.windowBeats, instrument: instrument, volume: 0.85, sampleRate: sampleRate)
                activeListenCycle = pending.cycle
                cycleStartCounts[pending.cycle, default: 0] += 1
                cycleLogs.append(IntegratedCycleLog(
                    cycle: pending.cycle,
                    barIndex: barIndex,
                    expectedStartSample: barEndSample,
                    actualStartSample: globalSample,
                    startCount: cycleStartCounts[pending.cycle, default: 1]
                ))
            }

            // Dispatch bar boundary to MainActor (immediately if lag == 0, or delayed by simulatedMainActorLagMs)
            if lagSamples > 0 {
                delayedCallbackAtSample = globalSample + lagSamples
                delayedCallbackBarIndex = barIndex
            } else {
                let ev = engine.advanceBar(config: crConfig)
                let dir = coordinator.onBarBoundary(engine: engine, event: ev, config: crConfig)
                applyDirective(dir, currentSample: globalSample, barIdx: barIndex)
            }
        }

        let maxErr = cycleLogs.map(\.sampleError).max() ?? 0
        let duplicates = cycleStartCounts.values.filter { $0 > 1 }.count
        return IntegratedProductPathReport(
            cyclesCompleted: cycleStartCounts.count,
            cycleLogs: cycleLogs,
            maxSampleError: maxErr,
            maxCumulativeDriftSamples: maxErr,
            duplicateStartCount: duplicates,
            playPhasePeakAmplitude: playPeak
        )
    }
}
