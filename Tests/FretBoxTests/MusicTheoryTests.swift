import Testing
@testable import FretBoxCore

@Suite("Music Theory Tests")
struct MusicTheoryTests {

    @Test("PitchClass transposition wraps cleanly across octaves")
    func pitchTransposition() {
        #expect(PitchClass.a.transposed(by: 3) == .c)
        #expect(PitchClass.c.transposed(by: -1) == .b)
        #expect(PitchClass.a.interval(to: .e) == 7)
        #expect(PitchClass.e.interval(to: .a) == 5)
    }

    @Test("Guitar and bass open string tuning maps fret pitches accurately")
    func instrumentTuning() {
        // Guitar 6th string (index 5) open is E, 5th fret is A
        #expect(Instrument.guitar.pitchClass(stringIndex: 5, fret: 0) == .e)
        #expect(Instrument.guitar.pitchClass(stringIndex: 5, fret: 5) == .a)
        // Guitar 1st string (index 0) open is E, 12th fret is E
        #expect(Instrument.guitar.pitchClass(stringIndex: 0, fret: 12) == .e)
        // Bass 4th string (index 3) open is E, 3rd fret is G
        #expect(Instrument.bass.pitchClass(stringIndex: 3, fret: 0) == .e)
        #expect(Instrument.bass.pitchClass(stringIndex: 3, fret: 3) == .g)
    }

    @Test("A minor pentatonic contains A, C, D, E, G")
    func minorPentatonicNotes() {
        let notes = ScaleType.minorPentatonic.pitchClasses(root: .a)
        #expect(notes == Set([.a, .c, .d, .e, .g]))
    }

    @Test("1625 Major in A produces Amaj7, F#m7, Bm7, E7")
    func turnaround1625Major() {
        let bars = ProgressionType.turnaround1625Major.bars(key: .a, oneChordQuality: .m7)
        #expect(bars.count == 4)
        #expect(bars[0].root == .a && bars[0].quality == .maj7)
        #expect(bars[1].root == .fSharp && bars[1].quality == .m7)
        #expect(bars[2].root == .b && bars[2].quality == .m7)
        #expect(bars[3].root == .e && bars[3].quality == .dom7 && bars[3].isDominantV7)
    }

    @Test("3rd up superimposition over Am7 yields Cmaj7 chord tones (C, E, G, B)")
    func thirdUpSuperimposition() {
        let am7 = ChordBar(id: 0, root: .a, quality: .m7)
        let tones = SuperimpositionOption.thirdUp.pitchClasses(over: am7, voicing: .tetrad)
        #expect(tones == Set([.c, .e, .g, .b]))
    }

    @Test("V7 bar override switches active scale to E altered on E7 bar")
    func v7OverrideContext() {
        let e7Bar = ChordBar(id: 3, root: .e, quality: .dom7, isDominantV7: true)
        let ctx = FretboardCalculator.activeContext(
            key: .a,
            selectedScale: .major,
            overlayEnabled: false,
            overlayScale: .minorPentatonic,
            followChordScale: false,
            v7Override: .altered,
            superimposition: .currentChord,
            voicing: .tetrad,
            activeBar: e7Bar
        )
        #expect(ctx.root == .e)
        #expect(ctx.scale == .altered)
    }

    @Test("Hide non-roots mode only returns root markers")
    func hideNonRoots() {
        let am7 = ChordBar(id: 0, root: .a, quality: .m7)
        let ctx = FretboardCalculator.activeContext(
            key: .a,
            selectedScale: .minorPentatonic,
            overlayEnabled: false,
            overlayScale: .blues,
            followChordScale: false,
            v7Override: .none,
            superimposition: .currentChord,
            voicing: .tetrad,
            activeBar: am7
        )
        let rootMarker = FretboardCalculator.marker(
            for: .a,
            context: ctx,
            displayMode: .scaleOnly,
            labelMode: .degree,
            hideNonRoots: true
        )
        let nonRootMarker = FretboardCalculator.marker(
            for: .c,
            context: ctx,
            displayMode: .scaleOnly,
            labelMode: .degree,
            hideNonRoots: true
        )
        #expect(rootMarker?.isRoot == true)
        #expect(rootMarker?.label == "R")
        #expect(nonRootMarker == nil)
    }

    @Test("PositionBox clamps and shifts within 0...22 frets")
    func positionBoxBounds() {
        let box = PositionBox(startFret: 5, endFret: 8)
        let shiftedRight = box.shifted(by: 20)
        #expect(shiftedRight.startFret == 19)
        #expect(shiftedRight.endFret == 22)

        let shiftedLeft = box.shifted(by: -10)
        #expect(shiftedLeft.startFret == 0)
        #expect(shiftedLeft.endFret == 3)
    }

    @Test("Organ and bass MIDI voicings sit in clearly audible frequency ranges")
    func audibleAudioRegisters() {
        let aOrganFreqs = ChordQuality.dom7.organMidiNotes(root: .a).map(BackingAudioConfig.midiToFrequency)
        #expect(aOrganFreqs.count == 4)
        #expect(aOrganFreqs.allSatisfy { $0 >= 190.0 && $0 <= 900.0 })

        let aBassFreq = BackingAudioConfig.midiToFrequency(ChordQuality.dom7.bassRootMidi(root: .a))
        #expect(aBassFreq >= 80.0 && aBassFreq <= 170.0)
    }

    @Test("Roman degree symbols format minor blues bars accurately")
    func romanDegreeSymbols() {
        let bars = ProgressionType.bluesMinor.bars(key: .a, oneChordQuality: .m7)
        #expect(bars[0].romanDegreeSymbol(relativeTo: .a) == "Im7")
        #expect(bars[1].romanDegreeSymbol(relativeTo: .a) == "IVm7")
        #expect(bars[8].romanDegreeSymbol(relativeTo: .a) == "♭VImaj7")
        #expect(bars[9].romanDegreeSymbol(relativeTo: .a) == "V7")
    }

    @Test("ImprovAdvisor highlights missing chord tones and scale characteristic notes")
    func improvAdvisorTips() {
        let a7Bar = ChordBar(id: 0, root: .a, quality: .dom7)
        let ctx = FretboardCalculator.activeContext(
            key: .a,
            selectedScale: .minorPentatonic,
            overlayEnabled: false,
            overlayScale: .majorPentatonic,
            followChordScale: false,
            v7Override: .none,
            superimposition: .currentChord,
            voicing: .tetrad,
            activeBar: a7Bar
        )
        let advice = ImprovAdvisor.advice(
            context: ctx,
            superimposition: .currentChord,
            voicing: .tetrad,
            displayMode: .scaleOnly,
            labelMode: .noteName
        )
        #expect(advice.primaryTip?.contains("C♯") == true)
        #expect(advice.primaryTip?.contains("A7") == true)

        let degreeAdvice = ImprovAdvisor.advice(
            context: ctx,
            superimposition: .currentChord,
            voicing: .tetrad,
            displayMode: .scaleOnly,
            labelMode: .degree
        )
        #expect(degreeAdvice.primaryTip?.contains("「3」") == true)
        #expect(degreeAdvice.scaleTip.contains("♭3"))
        #expect(!degreeAdvice.scaleTip.contains("（C）"))

        let dorianCtx = FretboardCalculator.activeContext(
            key: .a,
            selectedScale: .dorian,
            overlayEnabled: false,
            overlayScale: .majorPentatonic,
            followChordScale: false,
            v7Override: .none,
            superimposition: .currentChord,
            voicing: .tetrad,
            activeBar: ChordBar(id: 0, root: .a, quality: .m7)
        )
        let dorianAdvice = ImprovAdvisor.advice(
            context: dorianCtx,
            superimposition: .currentChord,
            voicing: .tetrad,
            displayMode: .scaleOnly,
            labelMode: .noteName
        )
        #expect(dorianAdvice.primaryTip == nil)
        #expect(dorianAdvice.scaleTip.contains("F♯"))
        #expect(dorianAdvice.scaleTips.count >= 5)

        // Every scale should provide 4 distinct tips
        for scale in ScaleType.allCases {
            let sCtx = FretboardCalculator.activeContext(
                key: .a,
                selectedScale: scale,
                overlayEnabled: false,
                overlayScale: .majorPentatonic,
                followChordScale: false,
                v7Override: .none,
                superimposition: .currentChord,
                voicing: .tetrad,
                activeBar: ChordBar(id: 0, root: .a, quality: .m7)
            )
            let sAdvice = ImprovAdvisor.advice(
                context: sCtx,
                superimposition: .currentChord,
                voicing: .tetrad,
                displayMode: .scaleOnly,
                labelMode: .degree
            )
            #expect(sAdvice.scaleTips.count >= 3)
            #expect(Set(sAdvice.scaleTips).count == sAdvice.scaleTips.count)
            for item in sAdvice.items {
                #expect(!item.styleName.isEmpty)
                let guitarLines = item.renderTabLines(root: .a, instrument: .guitar)
                let bassLines = item.renderTabLines(root: .a, instrument: .bass)
                #expect(guitarLines.count == 6)
                #expect(bassLines.count == 4)
            }

            let bassAdvice = ImprovAdvisor.advice(
                context: sCtx,
                superimposition: .currentChord,
                voicing: .tetrad,
                displayMode: .scaleOnly,
                labelMode: .degree,
                instrument: .bass
            )
            #expect(bassAdvice.items.count >= 2)
            #expect(!bassAdvice.items.contains(where: { $0.styleName.contains("Stevie Ray Vaughan") }))
        }
    }

    @Test("PhraseDatabase loads 100+ single and 100+ overlay phrases with valid TABs across keys")
    func phraseDatabaseIntegrity() {
        let db = PhraseDatabase.shared
        #expect(db.singlePhrases.count >= 100)
        #expect(db.overlayPhrases.count >= 100)

        let all = db.allPhrases
        let ids = Set(all.map(\.id))
        #expect(ids.count == all.count)

        let testKeys: [PitchClass] = [.c, .e, .g, .a]
        for record in all {
            #expect(!record.steps.isEmpty)
            #expect(!record.artistStyle.contains("Jaco / Pino"))
            if record.instrument == .bass {
                #expect(!record.artistStyle.contains("Stevie Ray Vaughan"))
            }

            for key in testKeys {
                let degItem = record.toScaleTipItem(root: key, preferFlat: key.prefersFlats, labelMode: .degree)
                let noteItem = record.toScaleTipItem(root: key, preferFlat: key.prefersFlats, labelMode: .noteName)
                #expect(!degItem.text.contains("{d:"))
                #expect(!noteItem.text.contains("{d:"))

                let resolved = degItem.resolvedSteps(root: key, instrument: record.instrument)
                #expect(resolved.count == record.steps.count)
                let maxString = record.instrument.stringCount
                for step in resolved {
                    for note in step.notes {
                        #expect(note.stringIndex >= 0 && note.stringIndex < maxString)
                        #expect(note.fret >= 0 && note.fret <= 24)
                    }
                }
            }
        }
    }

    @Test("GrooveFeel shuffle ratios sum to 1 beat and scales map to compatible chords")
    func shuffleAndRecommendedChords() {
        let down = GrooveFeel.shuffle.eighthSubdivisionBeats(isDownbeat: true)
        let up = GrooveFeel.shuffle.eighthSubdivisionBeats(isDownbeat: false)
        #expect(abs((down + up) - 1.0) < 0.0001)
        #expect(down > up)

        #expect(ScaleType.majorPentatonic.recommendedChordQuality == .maj7)
        #expect(ScaleType.minorPentatonic.recommendedChordQuality == .m7)
        #expect(ScaleType.mixolydian.recommendedChordQuality == .dom7)
        #expect(ScaleType.locrian.recommendedChordQuality == .m7b5)
    }
}
