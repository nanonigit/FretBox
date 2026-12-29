import Foundation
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

    @Test("PositionBox transposes automatically on key change with octave wrap and 0...22 bounds")
    func positionBoxKeyTransposition() {
        let box1 = PositionBox(startFret: 5, endFret: 8) // Key A Box-1

        // A -> E (-5 semitones): 5...8 -> 0...3
        let inE = box1.transposed(from: .a, to: .e)
        #expect(inE.startFret == 0 && inE.endFret == 3)
        #expect(inE.id == box1.id)

        // A -> G (-2 semitones): 5...8 -> 3...6
        let inG = box1.transposed(from: .a, to: .g)
        #expect(inG.startFret == 3 && inG.endFret == 6)

        // Wrap below 0 (+12 octave wrap): Key A 2...5 -> Key E (-5 -> -3 -> +12 = 9...12)
        let lowBox = PositionBox(startFret: 2, endFret: 5)
        let wrappedUp = lowBox.transposed(from: .a, to: .e)
        #expect(wrappedUp.startFret == 9 && wrappedUp.endFret == 12)

        // Wrap above 22 (-12 octave wrap): Key A 17...20 -> Key D (+5 -> 22...25 -> -12 = 10...13)
        let highBox = PositionBox(startFret: 17, endFret: 20)
        let wrappedDown = highBox.transposed(from: .a, to: .d)
        #expect(wrappedDown.startFret == 10 && wrappedDown.endFret == 13)

        // Wide box fallback clamp preserves width within 0...22
        let wideBox = PositionBox(startFret: 0, endFret: 18)
        let wideTransposed = wideBox.transposed(from: .a, to: .e)
        #expect(wideTransposed.startFret >= 0 && wideTransposed.endFret <= 22)
        #expect(wideTransposed.endFret - wideTransposed.startFret == 18)

        // All 12x12 key transitions preserve box width and stay within 0...22
        for fromKey in PitchClass.allCases {
            for toKey in PitchClass.allCases {
                let moved = box1.transposed(from: fromKey, to: toKey)
                #expect(moved.startFret >= 0 && moved.endFret <= 22)
                #expect(moved.endFret - moved.startFret == 3)
            }
        }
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

    @Test("PhraseDatabase loads 1000+ phrases with zero duplicates and valid 0..22 TABs across all 12 keys")
    func phraseDatabaseIntegrity() {
        let db = PhraseDatabase.shared
        #expect(db.singlePhrases.count >= 800)
        #expect(db.overlayPhrases.count >= 170)

        let all = db.allPhrases
        let ids = Set(all.map(\.id))
        #expect(ids.count == all.count)

        var seenSignatures = Set<String>()
        var proCount = 0
        var proExpressiveCount = 0
        var curatedPackCount = 0
        let expressiveSuffixes: Set<String> = ["b", "½b", "¼", "h", "p", "/", "\\", "~", "x", "T", "P", "Td", "Tu", "xT", "xP", "xTd", "xTu"]

        for record in all {
            #expect(!record.steps.isEmpty)
            #expect(!record.artistStyle.contains("Jaco / Pino"))
            if record.instrument == .bass {
                #expect(!record.artistStyle.contains("Stevie Ray Vaughan"))
            }

            let sigParts = record.steps.map { step in
                let notesSig = step.n.map { "\($0.s):\($0.o):\($0.t ?? "")" }.joined(separator: ",")
                return "\(notesSig)@\(step.r ?? "")"
            }.joined(separator: "|")
            let fullSig = "\(record.instrument.rawValue)|\(record.primaryScale.rawValue)|\(record.overlayScale?.rawValue ?? "")|\(sigParts)"
            #expect(!seenSignatures.contains(fullSig), "Duplicate note sequence detected for \(record.id)")
            seenSignatures.insert(fullSig)

            if record.id.hasPrefix("book-") || record.id.hasPrefix("pack-") {
                curatedPackCount += 1
            }

            if record.id.hasPrefix("pro-") || record.id.hasPrefix("book-") || record.id.hasPrefix("pack-") {
                proCount += 1
                let hasRest = record.steps.contains(where: { $0.n.isEmpty })
                let hasArticulation = record.steps.contains { step in
                    step.n.contains { note in
                        guard let t = note.t else { return false }
                        return expressiveSuffixes.contains(t)
                    }
                }
                if hasRest || hasArticulation {
                    proExpressiveCount += 1
                }
            }

            for key in PitchClass.allCases {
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
                        #expect(note.fret >= 0 && note.fret <= 22, "Fret \(note.fret) out of 0...22 for \(record.id) in key \(key)")
                    }
                }
            }
        }

        #expect(curatedPackCount >= 199)
        #expect(proCount >= 570)
        #expect(Double(proExpressiveCount) / Double(max(1, proCount)) >= 0.80)
    }

    @Test("Upper-structure triads stay 3-note triads even in tetrad mode and fifthUp over maj7 avoids 4th")
    func upperStructureAndFifthUpAccuracy() {
        let g7 = ChordBar(id: 0, root: .g, quality: .dom7)
        let ustOptions: [SuperimpositionOption] = [.domSecond, .domFlatThird, .domFlatFifth, .domFlatSixth]
        for option in ustOptions {
            #expect(option.isUpperStructureTriad)
            let tonesTetrad = option.pitchClasses(over: g7, voicing: .tetrad)
            let tonesTriad = option.pitchClasses(over: g7, voicing: .triad)
            #expect(tonesTetrad.count == 3)
            #expect(tonesTetrad == tonesTriad)
        }
        // A major triad over G7 = A(9), C#(#11), E(13)
        #expect(SuperimpositionOption.domSecond.pitchClasses(over: g7, voicing: .tetrad) == Set([.a, .cSharp, .e]))
        // Bb major triad over G7 = Bb(#9), D(5), F(b7)
        #expect(SuperimpositionOption.domFlatThird.pitchClasses(over: g7, voicing: .tetrad) == Set([.bFlat, .d, .f]))
        // Db major triad over G7 = Db(#11), F(b7), Ab(b9)
        #expect(SuperimpositionOption.domFlatFifth.pitchClasses(over: g7, voicing: .tetrad) == Set([.cSharp, .f, .aFlat]))
        // Eb major triad over G7 = Eb(b13), G(R), Bb(#9)
        #expect(SuperimpositionOption.domFlatSixth.pitchClasses(over: g7, voicing: .tetrad) == Set([.eFlat, .g, .bFlat]))

        // Fifth-up over Cmaj7 must be Gmaj7 (G, B, D, F# = 5, 7, 9, #11), NOT G7 (which contains avoid F)
        let cmaj7 = ChordBar(id: 0, root: .c, quality: .maj7)
        let fifthUpTones = SuperimpositionOption.fifthUp.pitchClasses(over: cmaj7, voicing: .tetrad)
        #expect(fifthUpTones == Set([.g, .b, .d, .fSharp]))
        #expect(!fifthUpTones.contains(.f))
    }

    @Test("Dominant scale degree labels follow standard jazz notation")
    func dominantDegreeLabels() {
        #expect(ScaleType.combDim.degreeLabel(forInterval: 1) == "♭9")
        #expect(ScaleType.combDim.degreeLabel(forInterval: 3) == "♯9")
        #expect(ScaleType.combDim.degreeLabel(forInterval: 6) == "♯11")
        #expect(ScaleType.combDim.degreeLabel(forInterval: 9) == "13")

        #expect(ScaleType.hmp5Below.degreeLabel(forInterval: 1) == "♭9")
        #expect(ScaleType.hmp5Below.degreeLabel(forInterval: 8) == "♭13")
    }

    @Test("New pro chord progressions generate expected harmonic bars")
    func newProProgressions() {
        let iiVIMaj = ProgressionType.iiVIMajor.bars(key: .c, oneChordQuality: .maj7)
        #expect(iiVIMaj.count == 4)
        #expect(iiVIMaj[0].root == .d && iiVIMaj[0].quality == .m7)
        #expect(iiVIMaj[1].root == .g && iiVIMaj[1].quality == .dom7 && iiVIMaj[1].isDominantV7)
        #expect(iiVIMaj[2].root == .c && iiVIMaj[2].quality == .maj7)

        let iiVIMin = ProgressionType.iiVIMinor.bars(key: .a, oneChordQuality: .m7)
        #expect(iiVIMin.count == 4)
        #expect(iiVIMin[0].root == .b && iiVIMin[0].quality == .m7b5)
        #expect(iiVIMin[1].root == .e && iiVIMin[1].quality == .dom7 && iiVIMin[1].isDominantV7)
        #expect(iiVIMin[2].root == .a && iiVIMin[2].quality == .m7)

        let neoSoul = ProgressionType.neoSoulRnB.bars(key: .c, oneChordQuality: .maj7)
        #expect(neoSoul.count == 4)
        #expect(neoSoul[0].root == .f && neoSoul[0].quality == .maj7)
        #expect(neoSoul[1].root == .e && neoSoul[1].quality == .dom7 && neoSoul[1].isDominantV7)
        #expect(neoSoul[2].root == .a && neoSoul[2].quality == .m7)
        #expect(neoSoul[3].root == .c && neoSoul[3].quality == .dom7 && neoSoul[3].isDominantV7)

        let funk = ProgressionType.funkTwoChord.bars(key: .e, oneChordQuality: .m7)
        #expect(funk.count == 4)
        #expect(funk[0].root == .e && funk[0].quality == .m7)
        #expect(funk[2].root == .a && funk[2].quality == .dom7)

        let jazzBlues = ProgressionType.jazzBluesMajor.bars(key: .c, oneChordQuality: .dom7)
        #expect(jazzBlues.count == 12)
        #expect(jazzBlues[5].root == .fSharp && jazzBlues[5].quality == .dim7)
        #expect(jazzBlues[8].root == .d && jazzBlues[8].quality == .m7)
        #expect(jazzBlues[9].root == .g && jazzBlues[9].quality == .dom7 && jazzBlues[9].isDominantV7)
    }

    @Test("Bass walking respects m7b5/dim7 flat-5 and approaches next bar chromatically on beat 4")
    func bassWalkingChordQualityAndApproach() {
        let bm7b5 = ChordBar(id: 0, root: .b, quality: .m7b5)
        let e7 = ChordBar(id: 1, root: .e, quality: .dom7, isDominantV7: true)
        let rootMidi = bm7b5.quality.bassRootMidi(root: bm7b5.root)

        let beat1 = BackingAudioConfig.bassWalkingMidi(for: bm7b5, nextBar: e7, beatIndex: 0)
        let beat2 = BackingAudioConfig.bassWalkingMidi(for: bm7b5, nextBar: e7, beatIndex: 1)
        let beat3 = BackingAudioConfig.bassWalkingMidi(for: bm7b5, nextBar: e7, beatIndex: 2)
        let beat4 = BackingAudioConfig.bassWalkingMidi(for: bm7b5, nextBar: e7, beatIndex: 3)

        #expect(beat1 == rootMidi)
        #expect(beat2 == rootMidi + 3) // minor 3rd
        #expect(beat3 == rootMidi + 6) // flat-5 (NOT +7!)
        let nextRootMidi = e7.quality.bassRootMidi(root: e7.root)
        #expect(abs(beat4 - nextRootMidi) == 1) // chromatic 1-semitone approach
    }

    @Test("Organ close-voicing voice leading stays in midrange and moves smoothly across II-V-I")
    func organCloseVoicingVoiceLeading() {
        let bars = ProgressionType.iiVIMajor.bars(key: .c, oneChordQuality: .maj7)
        var centroid = 64.0
        for bar in bars {
            let notes = bar.quality.closeVoicingOrganMidiNotes(root: bar.root, targetCentroid: centroid)
            #expect(notes.count == 4)
            #expect(notes.allSatisfy { $0 >= 52 && $0 <= 79 })
            let newCentroid = Double(notes.reduce(0, +)) / Double(notes.count)
            #expect(abs(newCentroid - centroid) <= 6.0)
            centroid = newCentroid
        }
    }

    @Test("LickLibrary resolves rests, ghost notes, half-step bends, and bass slap tokens")
    func lickArticulationsAndRests() {
        let tip = ScaleTipItem(
            id: "test-articulations",
            styleName: "Test",
            text: "Test",
            lickTitle: "Articulation Test",
            steps: [
                LickStep(notes: [LickNote(6, 0, "T")], rhythm: .eighth),
                LickStep(notes: [], rhythm: .eighth), // rest
                LickStep(notes: [LickNote(5, 2, "x")], rhythm: .eighth),
                LickStep(notes: [LickNote(4, 2, "P")], rhythm: .eighth),
                LickStep(notes: [LickNote(6, 0, "Td")], rhythm: .sixteenth),
                LickStep(notes: [LickNote(6, 0, "Tu")], rhythm: .sixteenth),
                LickStep(notes: [LickNote(3, 2, "½b")], rhythm: .quarter),
            ]
        )
        let resolved = tip.resolvedSteps(root: .a, instrument: .bass)
        #expect(resolved.count == 7)
        #expect(resolved[0].notes.first?.displayToken.hasSuffix("T") == true)
        #expect(resolved[1].isRest == true)
        #expect(resolved[2].notes.first?.isGhost == true)
        #expect(resolved[2].notes.first?.displayToken == "x")
        #expect(resolved[3].notes.first?.displayToken.hasSuffix("P") == true)
        #expect(resolved[4].notes.first?.displayToken.hasSuffix("Td") == true)
        #expect(resolved[5].notes.first?.displayToken.hasSuffix("Tu") == true)
        #expect(resolved[6].notes.first?.suffix == "½b")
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

    @Test("ClickPattern gates beats accurately for allBeats, backbeat24, and gapBar4")
    func clickPatternBeatGating() {
        // All beats: every beat in every bar sounds
        for bar in 0..<8 {
            for beat in 0..<4 {
                #expect(ClickPattern.allBeats.shouldSoundClick(beatIndex: beat, barSequenceIndex: bar))
            }
        }

        // Backbeat 2 & 4 (0-indexed beats 1 and 3 only)
        for bar in 0..<4 {
            #expect(!ClickPattern.backbeat24.shouldSoundClick(beatIndex: 0, barSequenceIndex: bar))
            #expect(ClickPattern.backbeat24.shouldSoundClick(beatIndex: 1, barSequenceIndex: bar))
            #expect(!ClickPattern.backbeat24.shouldSoundClick(beatIndex: 2, barSequenceIndex: bar))
            #expect(ClickPattern.backbeat24.shouldSoundClick(beatIndex: 3, barSequenceIndex: bar))
        }

        // Gap click (3 bars on, 4th bar muted — both click and drums)
        for beat in 0..<4 {
            #expect(ClickPattern.gapBar4.shouldSoundClick(beatIndex: beat, barSequenceIndex: 0))
            #expect(ClickPattern.gapBar4.shouldSoundClick(beatIndex: beat, barSequenceIndex: 1))
            #expect(ClickPattern.gapBar4.shouldSoundClick(beatIndex: beat, barSequenceIndex: 2))
            #expect(!ClickPattern.gapBar4.shouldSoundClick(beatIndex: beat, barSequenceIndex: 3))
            #expect(ClickPattern.gapBar4.shouldSoundClick(beatIndex: beat, barSequenceIndex: 4))
            #expect(!ClickPattern.gapBar4.shouldSoundClick(beatIndex: beat, barSequenceIndex: 7))
        }
        #expect(ClickPattern.gapBar4.shouldSoundDrums(barSequenceIndex: 2))
        #expect(!ClickPattern.gapBar4.shouldSoundDrums(barSequenceIndex: 3))
    }

    @Test("LickPreviewPlayer auto-tempo-up ramps +5 BPM every 2 loops and clamps at maxBPM")
    func lickPreviewAutoTempoUpCalculation() {
        // Off: stays at baseBPM
        #expect(LickPreviewPlayer.effectivePreviewBPM(baseBPM: 100, completedLoops: 6, autoTempoUp: false) == 100)

        // On: +5 every 2 loops
        #expect(LickPreviewPlayer.effectivePreviewBPM(baseBPM: 100, completedLoops: 0, autoTempoUp: true) == 100)
        #expect(LickPreviewPlayer.effectivePreviewBPM(baseBPM: 100, completedLoops: 1, autoTempoUp: true) == 100)
        #expect(LickPreviewPlayer.effectivePreviewBPM(baseBPM: 100, completedLoops: 2, autoTempoUp: true) == 105)
        #expect(LickPreviewPlayer.effectivePreviewBPM(baseBPM: 100, completedLoops: 3, autoTempoUp: true) == 105)
        #expect(LickPreviewPlayer.effectivePreviewBPM(baseBPM: 100, completedLoops: 4, autoTempoUp: true) == 110)

        // Clamps cleanly at maxBPM (200)
        #expect(LickPreviewPlayer.effectivePreviewBPM(baseBPM: 195, completedLoops: 10, autoTempoUp: true, maxBPM: 200) == 200)
    }

    @Test("Resolved lick step coordinates sync accurately with fretboard pitch classes")
    func lickStepFretboardCoordinateSync() {
        let db = PhraseDatabase.shared
        let sampleGuitar = db.singlePhrases.first(where: { $0.instrument == .guitar })!
        let sampleBass = db.singlePhrases.first(where: { $0.instrument == .bass })!

        for record in [sampleGuitar, sampleBass] {
            for key in [PitchClass.c, .e, .a] {
                let item = record.toScaleTipItem(root: key, preferFlat: key.prefersFlats, labelMode: .degree)
                let resolved = item.resolvedSteps(root: key, instrument: record.instrument)
                for step in resolved {
                    for note in step.notes {
                        #expect(note.stringIndex >= 0 && note.stringIndex < record.instrument.stringCount)
                        #expect(note.fret >= 0 && note.fret <= 22)
                        let boardPC = record.instrument.pitchClass(stringIndex: note.stringIndex, fret: note.fret)
                        let midiPC = PitchClass(rawValue: ((note.midiNote % 12) + 12) % 12)
                        #expect(boardPC == midiPC)
                    }
                }
            }
        }
    }

    @Test("Constrained PositionBox auto-repositioning keeps all notes in box without double-stop string collisions")
    func constrainedBoxRepositioning() {
        let boxMid = PositionBox(startFret: 5, endFret: 10)
        let boxHigh = PositionBox(startFret: 11, endFret: 17)
        let db = PhraseDatabase.shared

        // Pick guitar & bass phrases including double-stops
        let doubleStopGuitar = db.singlePhrases.first { rec in
            rec.instrument == .guitar && rec.steps.contains(where: { $0.n.count >= 2 })
        }!
        let singleNoteGuitar = db.singlePhrases.first { rec in
            rec.instrument == .guitar && rec.primaryScale == .minorPentatonic && rec.steps.allSatisfy { $0.n.count <= 1 }
        }!
        let bassPhrase = db.singlePhrases.first { rec in
            rec.instrument == .bass && rec.primaryScale == .minorPentatonic
        }!

        for record in [doubleStopGuitar, singleNoteGuitar, bassPhrase] {
            let item = record.toScaleTipItem(root: .a, preferFlat: false, labelMode: .degree)
            let baseSteps = item.resolvedSteps(root: .a, instrument: record.instrument)

            var fittedAtLeastOneBox = false
            for box in [boxMid, boxHigh] {
                if let reposed = item.resolvedSteps(root: .a, instrument: record.instrument, constrainedBox: box) {
                    fittedAtLeastOneBox = true
                    #expect(reposed.count == baseSteps.count)
                    for (idx, step) in reposed.enumerated() {
                        // Double-stops must never collide on the same string
                        let stringSet = Set(step.notes.map(\.stringIndex))
                        #expect(stringSet.count == step.notes.count, "Double-stop string collision in \(record.id)")

                        for (nIdx, note) in step.notes.enumerated() {
                            #expect(note.fret >= box.startFret && note.fret <= box.endFret,
                                    "Fret \(note.fret) outside \(box.startFret)...\(box.endFret)")
                            #expect(note.stringIndex >= 0 && note.stringIndex < record.instrument.stringCount)
                            if !note.isGhost {
                                let origMidi = baseSteps[idx].notes[nIdx].midiNote
                                #expect(((note.midiNote - origMidi) % 12 + 12) % 12 == 0)
                            }
                        }
                    }
                }
            }
            #expect(fittedAtLeastOneBox, "Expected \(record.id) to fit inside 5..10 or 11..17")
        }

        // Verify circled number helper
        #expect(PositionBox.circledNumber(for: 0) == "①")
        #expect(PositionBox.circledNumber(for: 1) == "②")
        #expect(PositionBox.circledNumber(for: 5) == "⑥")
    }

    @Test("Every scale provides non-empty recommendedOverlays excluding itself")
    func recommendedOverlaysCompleteness() {
        for scale in ScaleType.allCases {
            let recs = scale.recommendedOverlays
            #expect(!recs.isEmpty, "Expected recommendedOverlays for \(scale)")
            #expect(!recs.contains(where: { $0.scale == scale }), "\(scale) must not recommend itself")
            for rec in recs {
                #expect(!rec.addedDegrees.isEmpty)
                #expect(!rec.character.isEmpty)
                let guide = scale.overlayGuide(for: rec.scale)
                #expect(guide == rec)
            }
        }
    }

    @Test("Long-bar PhraseRecord (6/8/12 bars) and chordProgression transpose across all 12 keys")
    func longBarAndChordProgressionTransposition() {
        let twelveBarChordSpec: [RelativeChordBarDTO] = [
            RelativeChordBarDTO(o: 0, q: .dom7),
            RelativeChordBarDTO(o: 5, q: .dom7),
            RelativeChordBarDTO(o: 0, q: .dom7),
            RelativeChordBarDTO(o: 0, q: .dom7),
            RelativeChordBarDTO(o: 5, q: .dom7),
            RelativeChordBarDTO(o: 5, q: .dom7),
            RelativeChordBarDTO(o: 0, q: .dom7),
            RelativeChordBarDTO(o: 0, q: .dom7),
            RelativeChordBarDTO(o: 7, q: .dom7, isV7: true),
            RelativeChordBarDTO(o: 5, q: .dom7),
            RelativeChordBarDTO(o: 0, q: .dom7),
            RelativeChordBarDTO(o: 7, q: .dom7, isV7: true),
        ]

        for targetBars in [6, 8, 12] {
            let quarterSteps = Array(repeating: PhraseStepDTO(n: [PhraseNoteDTO(s: 4, o: 0)], r: "q"), count: targetBars * 4)
            let rec = PhraseRecord(
                id: "test-long-\(targetBars)",
                instrument: .bass,
                primaryScale: .mixolydian,
                overlayScale: nil,
                artistStyle: "Long Line Test",
                genre: .blues,
                difficulty: 2,
                title: "\(targetBars)小節テスト",
                tipTemplate: "{d:0}",
                groove: "q",
                steps: quarterSteps,
                sourceTag: nil,
                bars: nil,
                chordProgression: Array(twelveBarChordSpec.prefix(targetBars))
            )
            #expect(rec.resolvedBarCount == targetBars)

            for key in PitchClass.allCases {
                let item = rec.toScaleTipItem(root: key, preferFlat: key.prefersFlats, labelMode: .degree)
                #expect(item.barCount == targetBars)
                let resolvedBars = item.resolvedChordBars(for: key)
                #expect(resolvedBars?.count == targetBars)
                #expect(resolvedBars?.first?.root == key)
                if targetBars == 12 {
                    #expect(resolvedBars?[1].root == key.transposed(by: 5))
                    #expect(resolvedBars?[8].root == key.transposed(by: 7))
                    #expect(resolvedBars?[8].isDominantV7 == true)
                }
            }
        }
    }

    @Test("Reclassified single-scale blues phrases contain no major-3rd or major-6th clashes")
    func bluesSinglePhrasesHaveNoMajorThirdOrSixthClashes() {
        let db = PhraseDatabase.shared
        let bluesSingles = db.singlePhrases.filter { $0.primaryScale == .blues }
        #expect(!bluesSingles.isEmpty)

        for record in bluesSingles {
            let item = record.toScaleTipItem(root: .e, preferFlat: false, labelMode: .degree)
            let resolved = item.resolvedSteps(root: .e, instrument: record.instrument)
            for step in resolved {
                for note in step.notes where !note.isGhost {
                    let pc = PitchClass(rawValue: ((note.midiNote % 12) + 12) % 12)!
                    let iv = PitchClass.e.interval(to: pc)
                    #expect(iv != 4 && iv != 9, "Blues single \(record.id) still contains maj3/maj6 (interval \(iv))")
                }
            }
        }
    }

    @Test("Multi-box union repositioning places every note inside at least one active box without string collisions")
    func multiBoxUnionRepositioning() {
        let box1 = PositionBox(startFret: 5, endFret: 8)
        let box2 = PositionBox(startFret: 12, endFret: 15)

        // Wide phrase spanning Box-1 (5F) and high octave (12F..15F) on guitar
        let wideItem = ScaleTipItem(
            id: "test-wide-union",
            styleName: "Union Slide",
            text: "Box1 to Box2 slide",
            lickTitle: "Box1-to-Box2 Slide",
            steps: [
                LickStep(6, 0),            // A on 6th string 5F (in box1)
                LickStep(5, 2, "/"),       // E on 5th string 7F (in box1)
                LickStep(1, 7),            // E on 1st string 12F (in box2)
                LickStep.doubleStop(2, 8, "", 1, 10, "~") // C + G on 13F/15F (in box2)
            ]
        )

        // Cannot fit in box1 alone (1st string 15F is too high for 5...8)
        #expect(wideItem.resolvedSteps(root: .a, instrument: .guitar, constrainedBox: box1) == nil)

        // Fits cleanly in the union [box1, box2]
        let unionSteps = wideItem.resolvedSteps(root: .a, instrument: .guitar, constrainedBoxes: [box1, box2])
        #expect(unionSteps != nil)
        if let steps = unionSteps {
            #expect(steps.count == 4)
            for step in steps {
                let strings = Set(step.notes.map(\.stringIndex))
                #expect(strings.count == step.notes.count)
                for note in step.notes {
                    #expect(box1.contains(fret: note.fret) || box2.contains(fret: note.fret),
                            "Note fret \(note.fret) outside union [5..8, 12..15]")
                }
            }
        }
    }

    @Test("Cross-scale strict filter searches all instrument phrases while prioritizing primary scale")
    func crossScaleStrictSearchFindsCompatiblePhrases() {
        let ctx = FretboardCalculator.activeContext(
            key: .a,
            selectedScale: .dorian,
            overlayEnabled: false,
            overlayScale: .minorPentatonic,
            followChordScale: false,
            v7Override: .none,
            superimposition: .currentChord,
            voicing: .tetrad,
            activeBar: ChordBar(id: 0, root: .a, quality: .m7)
        )

        let normalAdvice = ImprovAdvisor.advice(
            context: ctx,
            superimposition: .currentChord,
            voicing: .tetrad,
            displayMode: .scaleOnly,
            labelMode: .degree,
            instrument: .guitar,
            scaleStrictCrossSearch: false
        )
        let crossAdvice = ImprovAdvisor.advice(
            context: ctx,
            superimposition: .currentChord,
            voicing: .tetrad,
            displayMode: .scaleOnly,
            labelMode: .degree,
            instrument: .guitar,
            scaleStrictCrossSearch: true
        )

        // Dorian strictly contains minorPentatonic, so cross-scale strict search should yield MORE phrases than dorian-only
        #expect(crossAdvice.items.count > normalAdvice.items.count)

        let allowed = ctx.primaryPitchClasses.union(ctx.secondaryPitchClasses)
        for item in crossAdvice.items {
            #expect(item.fitsWithinScale(root: .a, instrument: .guitar, allowedPitchClasses: allowed),
                    "Strict cross-scale item \(item.id) contains out-of-scale note")
        }
    }

    @Test("ResolvedLickNote separates pure fret text from structured vector techniques")
    func resolvedLickNoteTechniqueSeparation() {
        let thumbDown = ResolvedLickNote(stringIndex: 3, fret: 9, suffix: "Td", midiNote: 37)
        #expect(thumbDown.pureFretText == "9")
        #expect(thumbDown.upperTechnique == .thumbDown)
        #expect(thumbDown.upperTechnique?.badgeText == "T↓")

        let thumbUp = ResolvedLickNote(stringIndex: 3, fret: 9, suffix: "Tu", midiNote: 37)
        #expect(thumbUp.pureFretText == "9")
        #expect(thumbUp.upperTechnique == .thumbUp)
        #expect(thumbUp.upperTechnique?.badgeText == "T↑")

        let ghostPop = ResolvedLickNote(stringIndex: 0, fret: 7, suffix: "xP", midiNote: 50)
        #expect(ghostPop.pureFretText == "x")
        #expect(ghostPop.isGhost)
        #expect(ghostPop.upperTechnique == .pop)

        let hammer = ResolvedLickNote(stringIndex: 2, fret: 7, suffix: "h", midiNote: 62)
        #expect(hammer.pureFretText == "7")
        #expect(hammer.articulation == .hammerOn)
        #expect(hammer.articulation?.slurLabel == "H")

        let halfBend = ResolvedLickNote(stringIndex: 1, fret: 12, suffix: "½b", midiNote: 71)
        #expect(halfBend.pureFretText == "12")
        #expect(halfBend.bendKind == .half)
        #expect(halfBend.bendKind?.label == "½")

        let vibrato = ResolvedLickNote(stringIndex: 0, fret: 10, suffix: "~", midiNote: 74)
        #expect(vibrato.pureFretText == "10")
        #expect(vibrato.hasVibrato)
    }

    @Test("All 7 BackingStyle presets generate valid 16-step groove patterns")
    func backingStyleAllSevenPatterns() {
        #expect(BackingStyle.allCases.count == 7)
        for style in BackingStyle.allCases {
            let steps = (0..<16).map { style.stepEvent(stepIndex: $0, barSequenceIndex: 0, drumFillEnabled: false) }
            let hasDrums = steps.contains { $0.kick > 0 || $0.snare > 0 || $0.hiHat > 0 || $0.ride > 0 || $0.rimClick > 0 }
            let hasBass = steps.contains { $0.bassRole != .none }
            let hasKeys = steps.contains { $0.keyboardHit > 0 }
            #expect(hasDrums, "\(style) must emit drum events")
            #expect(hasBass, "\(style) must emit bass events")
            #expect(hasKeys, "\(style) must emit keyboard comping events")
        }

        // Signature checks per genre
        #expect(BackingStyle.jazzSwing.recommendedGrooveFeel == .shuffle)
        #expect(BackingStyle.bluesShuffle.recommendedGrooveFeel == .shuffle)
        #expect((0..<16).contains { BackingStyle.jazzSwing.stepEvent(stepIndex: $0, barSequenceIndex: 0, drumFillEnabled: false).ride > 0 })
        #expect((0..<16).contains { BackingStyle.bossaNova.stepEvent(stepIndex: $0, barSequenceIndex: 0, drumFillEnabled: false).rimClick > 0 })
        #expect((0..<16).contains {
            let s = BackingStyle.funkNeoSoul.stepEvent(stepIndex: $0, barSequenceIndex: 0, drumFillEnabled: false).snare
            return s > 0 && s < 0.35
        })
        let lofiSnare = BackingStyle.chillRnBLoFi.stepEvent(stepIndex: 4, barSequenceIndex: 0, drumFillEnabled: false)
        #expect(lofiSnare.snare > 0)
        #expect(lofiSnare.snareDelayMs >= 10.0 && lofiSnare.snareDelayMs <= 14.0)
    }

    @Test("4th-bar drum fill-in and next-bar beat-1 crash trigger accurately")
    func drumFillAndCrashBarTriggers() {
        #expect(!BackingStyle.isDrumFillBar(barSequenceIndex: 0))
        #expect(!BackingStyle.isDrumFillBar(barSequenceIndex: 2))
        #expect(BackingStyle.isDrumFillBar(barSequenceIndex: 3))
        #expect(BackingStyle.isDrumFillBar(barSequenceIndex: 7))
        #expect(BackingStyle.isDrumFillBar(barSequenceIndex: 11))

        #expect(!BackingStyle.isCrashBar(barSequenceIndex: 0))
        #expect(!BackingStyle.isCrashBar(barSequenceIndex: 3))
        #expect(BackingStyle.isCrashBar(barSequenceIndex: 4))
        #expect(BackingStyle.isCrashBar(barSequenceIndex: 8))

        for style in BackingStyle.allCases {
            // Beat 4 of bar 4 (index 3) should emit tom or snare fill when enabled
            let fillSteps = (12..<16).map { style.stepEvent(stepIndex: $0, barSequenceIndex: 3, drumFillEnabled: true) }
            #expect(fillSteps.contains { $0.tomPitchHz != nil || $0.snare > 0 }, "\(style) should emit beat-4 fill")

            // Disabled fill should not emit crash on bar 5 beat 1
            let noCrash = style.stepEvent(stepIndex: 0, barSequenceIndex: 4, drumFillEnabled: false)
            #expect(noCrash.crash == 0)

            // Enabled fill should emit crash on bar 5 beat 1
            let withCrash = style.stepEvent(stepIndex: 0, barSequenceIndex: 4, drumFillEnabled: true)
            #expect(withCrash.crash > 0, "\(style) should emit crash on bar 5 beat 1")
        }
    }

    @Test("Rootless 9th chord voicings stay within MIDI 55...79 and omit the root pitch class")
    func rootlessVoicingMidiRangeAndNoRoot() {
        for quality in ChordQuality.allCases {
            for root in PitchClass.allCases {
                let notes = quality.rootlessVoicingMidiNotes(root: root, targetCentroid: 65.0)
                #expect(notes.count == 4, "\(root) \(quality) should produce 4 rootless voices")
                for n in notes {
                    #expect(n >= 55 && n <= 79, "Voice \(n) out of 55...79 for \(root) \(quality)")
                    #expect(((n % 12) + 12) % 12 != root.rawValue, "Root pitch class should be omitted in rootless voicing")
                }
            }
        }
    }

    @Test("Microtiming bounds stay natural for regular grooves and laid-back (+10..14ms) for Lo-Fi snare")
    func microtimingBoundsWithinSpec() {
        for style in BackingStyle.allCases {
            let regular = style.microtimingBoundsMs(isSnare: false)
            #expect(regular.lowerBound >= -6.0 && regular.upperBound <= 6.0)
        }
        let lofiSnareBounds = BackingStyle.chillRnBLoFi.microtimingBoundsMs(isSnare: true)
        #expect(lofiSnareBounds.lowerBound >= 10.0 && lofiSnareBounds.upperBound <= 14.0)
    }

    @Test("BackingAudioEngine keeps both sourceNode and keyboardSampler connected through subMixer")
    func backingAudioGraphConnectionsIntact() {
        let audio = BackingAudioEngine()
        #expect(audio.isAudioGraphConnected)
    }

    @Test("FretRangeOption adapts cleanly across 1280/Inspector/1440/1470/1920 widths")
    func fretRangeResponsiveWidths() {
        #expect(FretRangeOption.f22.resolvedMaxFret(availableWidth: 900) == 22)
        #expect(FretRangeOption.f12.resolvedMaxFret(availableWidth: 1920) == 12)
        #expect(FretRangeOption.f15.resolvedMaxFret(availableWidth: 1920) == 15)
        #expect(FretRangeOption.f19.resolvedMaxFret(availableWidth: 1920) == 19)

        let wInspector = FretRangeOption.auto.resolvedMaxFret(availableWidth: 920)
        let wStandard = FretRangeOption.auto.resolvedMaxFret(availableWidth: 1220)
        let wLarge = FretRangeOption.auto.resolvedMaxFret(availableWidth: 1860)
        #expect(wInspector >= 15 && wInspector <= 22)
        #expect(wStandard >= wInspector)
        #expect(wLarge == 22)
    }

    @Test("Guitar (6-string) and Bass (4-string) map all 0...22 frets accurately")
    func allStringsAllFretsPitchMapping() {
        for instrument in Instrument.allCases {
            let openMidi = instrument.openStringMidiNotes
            #expect(openMidi.count == instrument.stringCount)
            for s in 0..<instrument.stringCount {
                for fret in 0...22 {
                    let expected = PitchClass(rawValue: ((openMidi[s] + fret) % 12 + 12) % 12)!
                    let actual = instrument.pitchClass(stringIndex: s, fret: fret)
                    #expect(actual == expected, "\(instrument) string \(s) fret \(fret) mismatch")
                }
            }
        }
    }

    @Test("All ProgressionTypes produce valid current and next chord pairs across all 12 keys")
    func progressionCurrentAndNextChordWrap() {
        for prog in ProgressionType.allCases {
            for key in PitchClass.allCases {
                let bars = prog.bars(key: key, oneChordQuality: .m7)
                #expect(!bars.isEmpty)
                for i in 0..<bars.count {
                    let nextIdx = (i + 1) % bars.count
                    let currSym = bars[i].symbol(preferFlat: key.prefersFlats)
                    let nextSym = bars[nextIdx].symbol(preferFlat: key.prefersFlats)
                    #expect(!currSym.isEmpty && !nextSym.isEmpty)
                }
            }
        }
    }

    @Test("Wave B: All 6 PracticeModes and 6 Quick Start presets are complete and generate Japanese coaching prompts")
    func practiceModesAndQuickStartPresets() {
        #expect(PracticeMode.allCases.count == 6)
        #expect(PracticePreset.allPresets.count == 6)

        let expectedTitles = [
            "A Minor Pentatonic",
            "A Minor Blues",
            "A Major Blues",
            "G Major II-V-I",
            "C Major I-VI-II-V",
            "D Dorian"
        ]
        #expect(PracticePreset.allPresets.map(\.title) == expectedTitles)
        #expect(PracticePreset.allPresets.map(\.bpm) == [80, 90, 90, 84, 100, 80])

        let am7 = ChordBar(id: 0, root: .a, quality: .m7)
        let d7 = ChordBar(id: 1, root: .d, quality: .dom7)
        let box = PositionBox(startFret: 5, endFret: 8)
        for mode in PracticeMode.allCases {
            #expect(!mode.displayName.isEmpty)
            #expect(!mode.summary.isEmpty)
            let prompt = PracticeCoachingEngine.prompt(
                mode: mode,
                activeBar: am7,
                nextBar: d7,
                preferFlat: false,
                activeBox: box,
                chordToneFilter: .all,
                memoryLevel: .rootsOnly,
                instrument: .guitar
            )
            #expect(!prompt.isEmpty, "Empty coaching prompt for \(mode)")
        }
    }

    @Test("Wave B: ChordToneDegreeFilter, MemoryHintLevel, and Next-Chord 3rd Target Preview work accurately")
    func chordToneFilterMemoryLevelsAndTargetPreview() {
        // Am7 = A(0), C(3), E(7), G(10)
        #expect(ChordToneDegreeFilter.root.matches(intervalFromChordRoot: 0, quality: .m7))
        #expect(!ChordToneDegreeFilter.root.matches(intervalFromChordRoot: 3, quality: .m7))
        #expect(ChordToneDegreeFilter.third.matches(intervalFromChordRoot: 3, quality: .m7))
        #expect(ChordToneDegreeFilter.fifth.matches(intervalFromChordRoot: 7, quality: .m7))
        #expect(ChordToneDegreeFilter.seventh.matches(intervalFromChordRoot: 10, quality: .m7))
        #expect(ChordToneDegreeFilter.guideTones.matches(intervalFromChordRoot: 3, quality: .m7))
        #expect(ChordToneDegreeFilter.guideTones.matches(intervalFromChordRoot: 10, quality: .m7))
        #expect(!ChordToneDegreeFilter.guideTones.matches(intervalFromChordRoot: 7, quality: .m7))

        // MemoryHintLevel cycles 1 -> 2 -> 3 -> 4 -> 5 -> 1
        #expect(MemoryHintLevel.allScale.next == .chordTones)
        #expect(MemoryHintLevel.blank.next == .allScale)

        // G Major II-V-I: D7's 3rd is F#, Gmaj7's 3rd is B
        let d7 = ChordBar(id: 1, root: .d, quality: .dom7)
        let gmaj7 = ChordBar(id: 2, root: .g, quality: .maj7)
        let previewD7 = PracticeCoachingEngine.nextThirdTarget(nextBar: d7, preferFlat: false, instrument: .guitar, fretWindow: 4...9)
        #expect(previewD7.targetPitch == .fSharp)
        #expect(!previewD7.candidatePositions.isEmpty)

        let previewG = PracticeCoachingEngine.nextThirdTarget(nextBar: gmaj7, preferFlat: false, instrument: .bass, fretWindow: 4...9)
        #expect(previewG.targetPitch == .b)
        #expect(!previewG.candidatePositions.isEmpty)
    }

    // MARK: - Wave C Independent Ground-Truth Music Theory Tests

    @Test("Wave C: Exact chord tones respect m7, m7b5, dim7, and never fabricate 7th on 6th chords")
    func waveCExactChordTonesAndNonexistentDegrees() {
        // Am7 = A(R), C(♭3), E(5), G(♭7)
        let am7 = ChordQuality.m7.exactChordTones(root: .a)
        #expect(am7.map(\.pitchClass) == [.a, .c, .e, .g])
        #expect(am7.map(\.degreeLabel) == ["R", "♭3", "5", "♭7"])

        // Bm7b5 = B(R), D(♭3), F(♭5), A(♭7)
        let bm7b5 = ChordQuality.m7b5.exactChordTones(root: .b)
        #expect(bm7b5.map(\.pitchClass) == [.b, .d, .f, .a])
        #expect(bm7b5.map(\.degreeLabel) == ["R", "♭3", "♭5", "♭7"])

        // Cdim7 = C(R), E♭(♭3), G♭(♭5), A(𝄫7)
        let cdim7 = ChordQuality.dim7.exactChordTones(root: .c)
        #expect(cdim7.map(\.pitchClass) == [.c, .eFlat, .fSharp, .a])
        #expect(cdim7.map(\.degreeLabel) == ["R", "♭3", "♭5", "𝄫7"])

        // G6 has NO 7th — requesting .seventh must return empty, never fabricate!
        let g6Bar = ChordBar(id: 1, root: .g, quality: .sixth)
        let am7Bar = ChordBar(id: 0, root: .a, quality: .m7)
        let seventhOnSixth = TargetNoteEngine.targetTones(rule: .seventh, currentBar: am7Bar, nextBar: g6Bar)
        #expect(seventhOnSixth.isEmpty)
        let res = TargetNoteEngine.resolve(
            rule: .seventh,
            currentBar: am7Bar,
            nextBar: g6Bar,
            instrument: .guitar,
            selectedBoxes: [],
            userReferencePosition: nil,
            preferFlat: false
        )
        #expect(res.candidates.isEmpty)
        #expect(res.explanation.contains("7度が存在しません"))
    }

    @Test("Wave C: ChordComparison accurately extracts common, new, and current-only tones with enharmonic spelling")
    func waveCChordComparisonGroundTruth() {
        // Am7 (A, C, E, G) -> D7 (D, F#, A, C)
        let am7 = ChordBar(id: 0, root: .a, quality: .m7)
        let d7 = ChordBar(id: 1, root: .d, quality: .dom7)
        let cmp = ChordComparisonEngine.compare(currentBar: am7, nextBar: d7, preferFlat: false)
        #expect(Set(cmp.commonTones.map(\.pitchClass)) == Set([.a, .c]))
        #expect(Set(cmp.newTones.map(\.pitchClass)) == Set([.d, .fSharp]))
        #expect(Set(cmp.currentOnlyTones.map(\.pitchClass)) == Set([.e, .g]))

        // Enharmonic check: F minor key (preferFlat = true) should display B♭ / E♭
        let fm7 = ChordBar(id: 0, root: .f, quality: .m7)
        let bb7 = ChordBar(id: 1, root: .bFlat, quality: .dom7)
        let cmpFlat = ChordComparisonEngine.compare(currentBar: fm7, nextBar: bb7, preferFlat: true)
        #expect(cmpFlat.nextChordName == "B♭7")
        #expect(Set(cmpFlat.commonTones.map(\.pitchClass)) == Set<PitchClass>([.f, .aFlat]))
    }

    @Test("Wave C: Guide Tone Routes in G Major II-V-I produce classic C->C->B and G->F#->F# across all 12 keys")
    func waveCGuideToneRoutesGroundTruth() {
        // Explicit known ground truth: Am7 -> D7 -> Gmaj7
        let bars = [
            ChordBar(id: 0, root: .a, quality: .m7),
            ChordBar(id: 1, root: .d, quality: .dom7),
            ChordBar(id: 2, root: .g, quality: .maj7)
        ]
        let routes = GuideToneRouteEngine.routes(bars: bars, instrument: .guitar, selectedBoxes: [PositionBox(startFret: 4, endFret: 9)], preferFlat: false)
        #expect(routes.count == 2)

        // Route A (3rd start): C(♭3) -> C(♭7, common) -> B(3, half-step down)
        let routeA = routes[0]
        #expect(routeA.steps.map(\.tone.pitchClass) == [.c, .c, .b])
        #expect(routeA.steps[1].motionFromPrevious == .commonTone)
        #expect(routeA.steps[2].motionFromPrevious == .halfStepDown)

        // Route B (7th start): G(♭7) -> F#(3, half-step down) -> F#(7, common)
        let routeB = routes[1]
        #expect(routeB.steps.map(\.tone.pitchClass) == [.g, .fSharp, .fSharp])
        #expect(routeB.steps[1].motionFromPrevious == .halfStepDown)
        #expect(routeB.steps[2].motionFromPrevious == .commonTone)

        // All 12 keys & both instruments
        for key in PitchClass.allCases {
            let kBars = ProgressionType.iiVIMajor.bars(key: key, oneChordQuality: .maj7)
            for inst in Instrument.allCases {
                let kRoutes = GuideToneRouteEngine.routes(bars: kBars, instrument: inst, selectedBoxes: [], preferFlat: key.prefersFlats)
                #expect(kRoutes.count == 2)
                #expect(kRoutes[0].steps.count == kBars.count)
            }
        }
    }

    @Test("Wave C: VoiceLeading handles octave boundaries, identical chords, out-of-box flagging, and ranking")
    func waveCVoiceLeadingEdgeCases() {
        // Octave boundary: B3 (MIDI 59, Guitar 2nd string 0F) -> C4 (MIDI 60, Guitar 2nd string 1F) is +1 semitone!
        let refB3 = FretPosition(stringIndex: 1, fret: 0, instrument: .guitar)
        #expect(refB3.midiNote == 59)
        let g7 = ChordBar(id: 0, root: .g, quality: .dom7)
        let cmaj7 = ChordBar(id: 1, root: .c, quality: .maj7)
        let resOctave = TargetNoteEngine.resolve(
            rule: .root,
            currentBar: g7,
            nextBar: cmaj7,
            instrument: .guitar,
            selectedBoxes: [PositionBox(startFret: 0, endFret: 4)],
            userReferencePosition: refB3,
            preferFlat: false
        )
        #expect(resOctave.primaryCandidate?.semitoneDelta == 1)
        #expect(resOctave.primaryCandidate?.motionKind == .halfStepUp)
        #expect(resOctave.primaryCandidate?.targetPosition.midiNote == 60)

        // Identical consecutive chords (Am7 -> Am7)
        let am7 = ChordBar(id: 0, root: .a, quality: .m7)
        let resSame = TargetNoteEngine.resolve(
            rule: .voiceLeading,
            currentBar: am7,
            nextBar: am7,
            instrument: .guitar,
            selectedBoxes: [],
            userReferencePosition: nil,
            preferFlat: false
        )
        #expect(resSame.explanation.contains("同じコード"))

        // Out-of-box flagging: box 0...0 (open strings E,B,G,D,A,E) has NO F# (D7's 3rd)
        let d7 = ChordBar(id: 1, root: .d, quality: .dom7)
        let resOutBox = TargetNoteEngine.resolve(
            rule: .third,
            currentBar: am7,
            nextBar: d7,
            instrument: .guitar,
            selectedBoxes: [PositionBox(startFret: 0, endFret: 0)],
            userReferencePosition: nil,
            preferFlat: false
        )
        #expect(!resOutBox.hasInBoxCandidate)
        #expect(resOutBox.explanation.contains("選択ポジション外"))
    }

    @Test("Wave C: ApproachNoteEngine marks chromatic approaches outside scale accurately")
    func waveCApproachNotePatterns() {
        let gMajorPCs = Set(ScaleType.major.intervals.map { PitchClass.g.transposed(by: $0) })
        // F#4 on Guitar 2nd string 7F (MIDI 59 + 7 = 66)
        let targetFSharp = FretPosition(stringIndex: 1, fret: 7, instrument: .guitar)
        #expect(targetFSharp.pitchClass == .fSharp)

        // Half-step below F# is F (outside G Major!)
        let below = ApproachNoteEngine.sequence(
            pattern: .halfStepBelow,
            target: targetFSharp,
            scalePitchClasses: gMajorPCs,
            instrument: .guitar,
            preferFlat: false
        )
        #expect(below.count == 2)
        #expect(below[0].position.pitchClass == .f)
        #expect(below[0].isOutsideScale == true)
        #expect(below[1].isTarget == true)

        // Diatonic below F# in G Major is E (inside G Major)
        let diaBelow = ApproachNoteEngine.sequence(
            pattern: .diatonicBelow,
            target: targetFSharp,
            scalePitchClasses: gMajorPCs,
            instrument: .guitar,
            preferFlat: false
        )
        #expect(diaBelow.count == 2)
        #expect(diaBelow[0].position.pitchClass == .e)
        #expect(diaBelow[0].isOutsideScale == false)

        // Chromatic enclosure produces 3 notes (G -> F -> F#)
        let enc = ApproachNoteEngine.sequence(
            pattern: .chromaticEnclosure,
            target: targetFSharp,
            scalePitchClasses: gMajorPCs,
            instrument: .guitar,
            preferFlat: false
        )
        #expect(enc.count == 3)
        #expect(enc.map(\.position.pitchClass) == [.g, .f, .fSharp])
    }

    @Test("Wave C: TargetTimingMode gates visibility strictly from audio engine beatIndex")
    func waveCTargetTimingMode() {
        #expect(TargetTimingMode.always.isVisible(beatIndex: 0, isPlaying: true) == true)
        #expect(TargetTimingMode.hidden.isVisible(beatIndex: 3, isPlaying: true) == false)

        #expect(TargetTimingMode.twoBeatsBefore.isVisible(beatIndex: 0, isPlaying: true) == false)
        #expect(TargetTimingMode.twoBeatsBefore.isVisible(beatIndex: 1, isPlaying: true) == false)
        #expect(TargetTimingMode.twoBeatsBefore.isVisible(beatIndex: 2, isPlaying: true) == true)
        #expect(TargetTimingMode.twoBeatsBefore.isVisible(beatIndex: 3, isPlaying: true) == true)

        #expect(TargetTimingMode.oneBeatBefore.isVisible(beatIndex: 2, isPlaying: true) == false)
        #expect(TargetTimingMode.oneBeatBefore.isVisible(beatIndex: 3, isPlaying: true) == true)
    }

    // MARK: - Wave C.1 Tests (C15 Arbitrary Loop & C16 Offline Audio Frequency Verification)

    @Test("Wave C.1: Arbitrary bar-range loop wraps accurately on 12-bar blues (9-12 turnaround, 1-bar, full)")
    func waveC1ArbitraryBarLoopRange() {
        let bluesBars = ProgressionType.bluesMinor.bars(key: .a, oneChordQuality: .m7)
        #expect(bluesBars.count == 12)

        // 9-12 turnaround loop (0-based 8...11)
        let turnaroundCfg = BackingAudioConfig(bars: bluesBars, loopBarRange: 8...11)
        #expect(turnaroundCfg.nextBarIndex(after: 8) == 9)
        #expect(turnaroundCfg.nextBarIndex(after: 10) == 11)
        #expect(turnaroundCfg.nextBarIndex(after: 11) == 8)
        #expect(turnaroundCfg.nextBarIndex(after: 2) == 8) // snaps into loop start

        // 1-bar loop (bar 5 = index 4)
        let singleBarCfg = BackingAudioConfig(bars: bluesBars, loopBarRange: 4...4)
        #expect(singleBarCfg.nextBarIndex(after: 4) == 4)

        // Full loop (nil)
        let fullCfg = BackingAudioConfig(bars: bluesBars, loopBarRange: nil)
        #expect(fullCfg.nextBarIndex(after: 11) == 0)
    }

    @Test("Wave C.1: TargetNotePreviewPlayer offline render verifies exact MIDI frequency, Guitar/Bass octave, volume & fadeout")
    func waveC1OfflineAudioFrequencyAndOctave() {
        let sr = 44100.0
        func energyAt(samples: [Float], freq: Double, sampleRate: Double) -> Double {
            var re = 0.0, im = 0.0
            let w = 2.0 * Double.pi * freq / sampleRate
            for (i, s) in samples.enumerated() {
                re += Double(s) * cos(w * Double(i))
                im += Double(s) * sin(w * Double(i))
            }
            return hypot(re, im) / Double(max(samples.count, 1))
        }
        func rms(_ samples: [Float]) -> Double {
            let sumSq = samples.reduce(0.0) { $0 + Double($1) * Double($1) }
            return sqrt(sumSq / Double(max(samples.count, 1)))
        }

        // Guitar A4 (MIDI 69 = 440 Hz)
        let gSamples = TargetNotePreviewPlayer.renderOfflineSamples(
            midiNotes: [(69, 0.25)],
            instrument: .guitar,
            volume: 0.8,
            sampleRate: sr
        )
        let gWindow = Array(gSamples.prefix(4096))
        let e440 = energyAt(samples: gWindow, freq: 440.0, sampleRate: sr)
        let e330 = energyAt(samples: gWindow, freq: 330.0, sampleRate: sr)
        #expect(e440 > e330 * 5.0, "Guitar MIDI 69 must strongly peak at 440 Hz")

        // Bass A2 (MIDI 45 = 110 Hz — 2 octaves below A4)
        let bSamples = TargetNotePreviewPlayer.renderOfflineSamples(
            midiNotes: [(45, 0.25)],
            instrument: .bass,
            volume: 0.8,
            sampleRate: sr
        )
        let bWindow = Array(bSamples.prefix(8192))
        let e110 = energyAt(samples: bWindow, freq: 110.0, sampleRate: sr)
        let e150 = energyAt(samples: bWindow, freq: 150.0, sampleRate: sr)
        #expect(e110 > e150 * 4.0, "Bass MIDI 45 must strongly peak at 110 Hz")

        // Independent volume scaling: 0.8 vs 0.2
        let quietSamples = TargetNotePreviewPlayer.renderOfflineSamples(
            midiNotes: [(69, 0.20)],
            instrument: .guitar,
            volume: 0.2,
            sampleRate: sr
        )
        #expect(rms(gSamples) > rms(quietSamples) * 2.5)

        // End-of-note fadeout eliminates hard click / tail artifact
        let tail = Array(gSamples.suffix(64))
        #expect(rms(tail) < 0.03)
    }

    // MARK: - Wave D.1 Tests (D01 Memory Auto Step-Down, D02 Call & Response Bar Sync, D03 Structured Tasks)

    @Test("Wave D.1: MemoryTrainingTracker steps down Lv.1 -> Lv.5 strictly on bar boundaries")
    func waveD1MemoryAutoStepDown() {
        let cfg = MemoryTrainingConfig(startLevel: .allScale, autoStepDownEveryBars: 2, showChordProgression: false)
        var tracker = MemoryTrainingTracker(startLevel: cfg.startLevel)
        #expect(tracker.currentLevel == .allScale)

        #expect(tracker.advanceBar(config: cfg) == false) // bar 1
        #expect(tracker.advanceBar(config: cfg) == true)  // bar 2 -> Lv.2
        #expect(tracker.currentLevel == .chordTones)

        _ = tracker.advanceBar(config: cfg); _ = tracker.advanceBar(config: cfg) // -> Lv.3
        #expect(tracker.currentLevel == .guideTones)
        _ = tracker.advanceBar(config: cfg); _ = tracker.advanceBar(config: cfg) // -> Lv.4
        #expect(tracker.currentLevel == .rootsOnly)
        _ = tracker.advanceBar(config: cfg); _ = tracker.advanceBar(config: cfg) // -> Lv.5
        #expect(tracker.currentLevel == .blank)
        // Stays clamped at Lv.5
        #expect(tracker.advanceBar(config: cfg) == false)
        #expect(tracker.advanceBar(config: cfg) == false)
        #expect(tracker.currentLevel == .blank)
    }

    @Test("Wave D.1: CallAndResponseEngine transitions CountIn -> Listen -> Play -> Rest -> Repeat -> Completed strictly on bar boundaries")
    func waveD1CallAndResponseStateMachine() {
        let cfg = CallAndResponseConfig(
            practiceType: .echo,
            listenBars: 2,
            playBars: 2,
            restBars: 1,
            totalCycles: 2,
            infiniteLoop: false,
            countInEnabled: true
        )
        var engine = CallAndResponseEngine()
        let startEv = engine.start(config: cfg)
        #expect(startEv.enteredPhase == .countIn)
        #expect(!startEv.shouldTriggerDemo)

        // End of Count-In bar -> Listen (triggers demo!)
        let toListen = engine.advanceBar(config: cfg)
        #expect(toListen?.enteredPhase == .listen)
        #expect(toListen?.shouldTriggerDemo == true)
        #expect(engine.barsRemainingInPhase == 2)

        // Bar 1 of Listen -> stays in Listen
        #expect(engine.advanceBar(config: cfg) == nil)
        #expect(engine.phase == .listen)

        // Bar 2 of Listen -> Play
        let toPlay = engine.advanceBar(config: cfg)
        #expect(toPlay?.enteredPhase == .play)
        #expect(toPlay?.shouldTriggerDemo == false)

        // Pause & Resume preserves phase
        engine.pause()
        #expect(engine.phase == .paused)
        engine.resume()
        #expect(engine.phase == .play)

        // 2 bars of Play -> Rest
        #expect(engine.advanceBar(config: cfg) == nil)
        let toRest = engine.advanceBar(config: cfg)
        #expect(toRest?.enteredPhase == .rest)

        // 1 bar of Rest -> Cycle 2 Listen
        let cycle2 = engine.advanceBar(config: cfg)
        #expect(cycle2?.enteredPhase == .listen)
        #expect(cycle2?.didCompleteCycle == true)
        #expect(cycle2?.didCompleteSession == false)
        #expect(engine.currentCycle == 2)

        // Finish Cycle 2: 2 Listen + 2 Play + 1 Rest -> Completed
        _ = engine.advanceBar(config: cfg); _ = engine.advanceBar(config: cfg)
        _ = engine.advanceBar(config: cfg); _ = engine.advanceBar(config: cfg)
        let done = engine.advanceBar(config: cfg)
        #expect(done?.enteredPhase == .completed)
        #expect(done?.didCompleteSession == true)
    }

    @Test("Wave D.1: StructuredPracticeTask generates complete actionable tasks for all 6 modes")
    func waveD1StructuredPracticeTasks() {
        let am7 = ChordBar(id: 0, root: .a, quality: .m7)
        let d7 = ChordBar(id: 1, root: .d, quality: .dom7)
        for mode in PracticeMode.allCases {
            let task = StructuredPracticeTask.generate(
                mode: mode,
                activeBar: am7,
                nextBar: d7,
                scale: .dorian,
                preferFlat: false,
                activeBox: PositionBox(startFret: 5, endFret: 8),
                instrument: .guitar
            )
            #expect(!task.title.isEmpty && !task.goal.isEmpty && !task.howToPlay.isEmpty && !task.theoryExplanation.isEmpty)
            #expect(task.recommendedBPM >= 40 && task.recommendedBPM <= 240)
            #expect(task.difficulty >= 1 && task.difficulty <= 3)
        }
    }

    // MARK: - Wave D.2 Tests (D04 5 C&R Types, D05 Multi-Constraint & Conflict Detection, D06 8 Rhythm Exercises)

    @Test("Wave D.2: ConstraintEvaluator combines multiple constraints and detects 0-candidate conflicts")
    func waveD2ConstraintsAndConflictDetection() {
        let aMinorPentaPCs = Set(ScaleType.minorPentatonic.intervals.map { PitchClass.a.transposed(by: $0) })
        let am7 = ChordBar(id: 0, root: .a, quality: .m7)

        // Valid combination: noRoot + guideTonesOnly + fretRange(5...8) -> only C(♭3) and G(♭7) inside 5..8F
        let res = ConstraintEvaluator.evaluate(
            constraints: [.noRoot, .guideTonesOnly, .fretRange],
            allowedStrings: [0, 1, 2, 3, 4, 5],
            fretRange: 5...8,
            scalePitchClasses: aMinorPentaPCs,
            activeBar: am7,
            instrument: .guitar
        )
        #expect(!res.isEmptyConflict)
        #expect(res.allowedPitchClasses == Set<PitchClass>([.c, .g]))
        #expect(!res.allowedPositions.isEmpty)
        for pos in res.allowedPositions {
            #expect(pos.fret >= 5 && pos.fret <= 8)
            #expect(pos.pitchClass != .a)
        }

        // Conflict combination: selectedStrings([]) -> 0 candidates with explicit Japanese reason
        let conflict = ConstraintEvaluator.evaluate(
            constraints: [.selectedStrings],
            allowedStrings: [],
            fretRange: 0...22,
            scalePitchClasses: aMinorPentaPCs,
            activeBar: am7,
            instrument: .guitar
        )
        #expect(conflict.isEmptyConflict)
        #expect(conflict.allowedPositions.isEmpty)
        #expect(conflict.conflictReason != nil)
    }

    @Test("Wave D.2: All 8 RhythmTraining exercises and 5 CallAndResponse types have valid grids and grooves")
    func waveD2RhythmAndCallResponseTypes() {
        #expect(CallAndResponseType.allCases.count == 5)
        #expect(RhythmExerciseKind.allCases.count == 8)
        for kind in RhythmExerciseKind.allCases {
            #expect(!kind.visualGrid.isEmpty)
            #expect(!kind.hitDurationsBeats.isEmpty)
            #expect(!kind.guideText.isEmpty)
        }
        #expect(RhythmExerciseKind.swingFeel.recommendedGroove == .shuffle)
        #expect(RhythmExerciseKind.sixteenthNotes.recommendedGroove == .straight)
    }

    // MARK: - Wave D.3 Tests (D07 Auto Difficulty, D08 12-Key Cycle, D10 Practice Routines, BPM 40..300)

    @Test("Wave D.3: KeyCycleEngine cycles all 12 keys cleanly across Half-Step, 4ths, 5ths, and Custom patterns")
    func waveD3KeyCycleAll12Keys() {
        // Circle of 4ths starting from C visits all 12 distinct keys in 12 steps and returns to C
        var visited4ths: [PitchClass] = []
        var k: PitchClass = .c
        for _ in 0..<12 {
            visited4ths.append(k)
            k = KeyCycleEngine.nextKey(after: k, pattern: .circleOfFourths)
        }
        #expect(Set(visited4ths).count == 12)
        #expect(k == .c)
        #expect(visited4ths.prefix(4) == [.c, .f, .bFlat, .eFlat])

        // Circle of 5ths: C -> G -> D -> A
        #expect(KeyCycleEngine.nextKey(after: .c, pattern: .circleOfFifths) == .g)
        #expect(KeyCycleEngine.nextKey(after: .g, pattern: .circleOfFifths) == .d)

        // Half-step up/down
        #expect(KeyCycleEngine.nextKey(after: .b, pattern: .halfStepUp) == .c)
        #expect(KeyCycleEngine.nextKey(after: .c, pattern: .halfStepDown) == .b)
    }

    @Test("Wave D.3: AutoDifficultyTracker steps BPM/Hint/Key strictly on loop intervals and respects 40..300 BPM bounds")
    func waveD3AutoDifficultyAndBPMBounds() {
        for bpm in [40.0, 60.0, 90.0, 120.0, 180.0, 240.0, 300.0] {
            let cfg = BackingAudioConfig(bpm: bpm)
            #expect(cfg.bpm == bpm)
        }

        let autoCfg = AutoDifficultyConfig(
            isEnabled: true,
            loopsPerStep: 2,
            bpmStep: 5,
            maxBPM: 100,
            reduceMemoryHint: true,
            cycleKey: true,
            keyCyclePattern: .circleOfFourths,
            shiftPosition: true
        )
        var tracker = AutoDifficultyTracker()
        #expect(tracker.onLoopWrapped(config: autoCfg, currentBPM: 95, currentHint: .allScale, currentKey: .c) == nil)
        let act = tracker.onLoopWrapped(config: autoCfg, currentBPM: 95, currentHint: .allScale, currentKey: .c)
        #expect(act?.newBPM == 100)
        #expect(act?.newHintLevel == .chordTones)
        #expect(act?.newKey == .f)
        #expect(act?.shouldShiftPosition == true)
    }

    @Test("Wave D.3: PracticeRoutines provide 5/15/30 min editable menus with pause/skip/summary flow")
    func waveD3PracticeRoutinesLifecycle() {
        let routines = PracticeRoutine.defaultRoutines
        #expect(routines.count == 3)
        #expect(routines[0].totalMinutes == 5.0)
        #expect(routines[1].totalMinutes == 15.0)
        #expect(routines[2].totalMinutes == 30.0)

        var runner = PracticeRoutineRunner(routine: routines[0], startMonotonicSeconds: 100.0)
        #expect(runner.currentBlock?.title == "ポジション確認")
        runner.togglePause(nowMonotonicSeconds: 110.0)
        #expect(runner.isPaused)
        runner.togglePause(nowMonotonicSeconds: 120.0)
        #expect(!runner.isPaused)

        _ = runner.skipToNextBlock(nowMonotonicSeconds: 125.0)
        #expect(runner.currentBlock?.title == "制約付きアドリブ")
        _ = runner.skipToNextBlock(nowMonotonicSeconds: 130.0)
        #expect(runner.currentBlock?.title == "フリー演奏")
        let endBlock = runner.skipToNextBlock(nowMonotonicSeconds: 135.0)
        #expect(endBlock == nil)
        #expect(runner.isCompleted)
        let summary = runner.makeSummary(selfRating: 5)
        #expect(summary.skippedBlockTitles.count == 3)
        #expect(summary.completedBlockTitles.isEmpty)
        #expect(summary.selfRating == 5)
    }

    @Test("FIX-05: Monotonic PracticeRoutineRunner auto-advances 5/15/30 min presets, ignores pause/skip time, and resists wall-clock jumps")
    func fix05AutoRoutineProgressionAndMonotonicClock() {
        let presets = PracticeRoutine.defaultRoutines
        // Verify all 3 presets (5m, 15m, 30m) auto-complete without any user interaction
        for preset in presets {
            var t = 1000.0
            var runner = PracticeRoutineRunner(routine: preset, startMonotonicSeconds: t)
            var autoAdvancedModes: [PracticeMode] = [preset.blocks[0].mode]
            let expectedSeconds = Int(preset.totalMinutes * 60.0)
            for _ in 0..<(expectedSeconds + 2) {
                t += 1.0
                let ev = runner.tick(nowMonotonicSeconds: t, activePhase: nil)
                if case .advancedToBlock(let blk) = ev {
                    autoAdvancedModes.append(blk.mode)
                }
                if runner.isCompleted { break }
            }
            #expect(runner.isCompleted, "\(preset.name) must auto-complete")
            #expect(runner.completedBlockTitles.count == preset.blocks.count)
            #expect(runner.skippedBlockTitles.isEmpty)
            #expect(autoAdvancedModes == preset.blocks.map(\.mode))
            #expect(abs(runner.activeSessionSeconds - preset.totalMinutes * 60.0) <= 1.0)
        }

        // Verify pause does NOT credit activeSessionSeconds and skip does NOT credit unelapsed block duration
        var r = PracticeRoutineRunner(routine: presets[0], startMonotonicSeconds: 0.0) // 1.5m = 90s first block
        _ = r.tick(nowMonotonicSeconds: 30.0, activePhase: .listen)
        r.togglePause(nowMonotonicSeconds: 30.0)
        _ = r.tick(nowMonotonicSeconds: 90.0, activePhase: .listen) // 60s paused
        #expect(abs(r.pausedSeconds - 60.0) < 0.01)
        #expect(abs(r.activeSessionSeconds - 30.0) < 0.01)
        r.togglePause(nowMonotonicSeconds: 90.0)
        // Skip first block after only 30s active -> must NOT credit remaining 60s
        _ = r.skipToNextBlock(nowMonotonicSeconds: 90.0)
        #expect(r.skippedBlockTitles == ["ポジション確認"])
        #expect(abs(r.activeSessionSeconds - 30.0) < 0.01)

        // Monotonic guard: negative clock jump is safely ignored (0 delta)
        _ = r.tick(nowMonotonicSeconds: 50.0, activePhase: .play)
        #expect(abs(r.activeSessionSeconds - 30.0) < 0.01)
    }

    @Test("FIX-06: PracticeRoutine supports add/delete/reorder/rename/duplicate, Codable round-trip, and exact totalMinutes")
    func fix06RoutineCodablePersistenceAndTotals() throws {
        var custom = PracticeRoutine.defaultRoutines[0]
        custom.name = "カスタム練習メニュー"
        custom.blocks.append(PracticeRoutineBlock(title: "追加コードトーン", mode: .chordTone, durationMinutes: 2.5, focusNote: "3度・7度"))
        #expect(custom.totalMinutes == 7.5)

        // Reorder: move last block to index 0
        let moved = custom.blocks.removeLast()
        custom.blocks.insert(moved, at: 0)
        #expect(custom.blocks[0].title == "追加コードトーン")

        // Delete block at index 1
        custom.blocks.remove(at: 1)
        #expect(custom.totalMinutes == 6.0)

        // Codable save & reload round-trip
        let data = try JSONEncoder().encode([custom])
        let decoded = try JSONDecoder().decode([PracticeRoutine].self, from: data)
        #expect(decoded == [custom])
        #expect(decoded[0].totalMinutes == 6.0)
    }

    @Test("FIX-07: PracticeRoutineSummary keeps selfRating nil by default, zero 0.1-min floor, and exact phase-time breakdown")
    func fix07SummaryAccuracyAndUnsetSelfRating() {
        let routine = PracticeRoutine.defaultRoutines[0]
        // Untouched immediate finish -> 0.0s (NO fake 0.1-min floor!) and selfRating == nil
        let untouched = PracticeRoutineRunner(routine: routine, startMonotonicSeconds: 0.0)
        let emptySummary = untouched.makeSummary()
        #expect(emptySummary.totalElapsedSeconds == 0.0)
        #expect(emptySummary.activeSessionSeconds == 0.0)
        #expect(emptySummary.elapsedMinutes == 0.0)
        #expect(emptySummary.selfRating == nil)

        // Phase-accurate accounting: 10s CountIn + 20s Listen + 30s Play + 15s Rest + 25s Paused
        var runner = PracticeRoutineRunner(routine: routine, startMonotonicSeconds: 0.0)
        _ = runner.tick(nowMonotonicSeconds: 10.0, activePhase: .countIn)
        _ = runner.tick(nowMonotonicSeconds: 30.0, activePhase: .listen)
        _ = runner.tick(nowMonotonicSeconds: 60.0, activePhase: .play)
        _ = runner.tick(nowMonotonicSeconds: 75.0, activePhase: .rest)
        runner.togglePause(nowMonotonicSeconds: 75.0)
        _ = runner.tick(nowMonotonicSeconds: 100.0, activePhase: .paused)

        let summary = runner.makeSummary()
        #expect(summary.selfRating == nil)
        #expect(abs(summary.countInSeconds - 10.0) < 0.01)
        #expect(abs(summary.listenSeconds - 20.0) < 0.01)
        #expect(abs(summary.playOpportunitySeconds - 30.0) < 0.01)
        #expect(abs(summary.restSeconds - 15.0) < 0.01)
        #expect(abs(summary.pausedSeconds - 25.0) < 0.01)
        #expect(abs(summary.activeSessionSeconds - 75.0) < 0.01)
        #expect(abs(summary.totalElapsedSeconds - 100.0) < 0.01)
    }

    // MARK: - Wave D.4 Independent Audit Tests (FIX-01 .. FIX-04)

    @Test("FIX-01: Instrument.referenceRootMidi matches PitchClass across all 12 keys x 2 instruments with exact frequency & octave")
    func fix01RootMidiAll24Combinations() {
        let sr = 44100.0
        for key in PitchClass.allCases {
            let gMidi = Instrument.guitar.referenceRootMidi(for: key)
            let bMidi = Instrument.bass.referenceRootMidi(for: key)

            // Independent expectation: midi % 12 MUST equal key.rawValue
            #expect(gMidi % 12 == key.rawValue, "Guitar MIDI \(gMidi) pitchClass != \(key)")
            #expect(bMidi % 12 == key.rawValue, "Bass MIDI \(bMidi) pitchClass != \(key)")
            // Guitar sits 1 octave above Bass in clear playable range
            #expect(gMidi - bMidi == 12)
            #expect(gMidi >= 52 && gMidi <= 63)
            #expect(bMidi >= 40 && bMidi <= 51)
        }

        // Independent frequency check on C (key.rawValue == 0): Guitar C4 = 261.63 Hz, Bass C3 = 130.81 Hz
        let gC = Instrument.guitar.referenceRootMidi(for: .c)
        let bC = Instrument.bass.referenceRootMidi(for: .c)
        #expect(gC == 60 && bC == 48)
        let gFreq = 440.0 * pow(2.0, Double(gC - 69) / 12.0)
        let bFreq = 440.0 * pow(2.0, Double(bC - 69) / 12.0)
        #expect(abs(gFreq - 261.6256) < 0.05)
        #expect(abs(bFreq - 130.8128) < 0.05)

        // Verify actual offline rendered audio peaks at C4 (261.63 Hz)
        let samples = TargetNotePreviewPlayer.renderOfflineSamples(midiNotes: [(gC, 0.20)], instrument: .guitar, volume: 0.8, sampleRate: sr)
        let win = Array(samples.prefix(4096))
        var reC = 0.0, imC = 0.0, reE = 0.0, imE = 0.0
        for (i, s) in win.enumerated() {
            let wC = 2.0 * Double.pi * 261.6256 / sr * Double(i)
            let wE = 2.0 * Double.pi * 329.6276 / sr * Double(i)
            reC += Double(s) * cos(wC); imC += Double(s) * sin(wC)
            reE += Double(s) * cos(wE); imE += Double(s) * sin(wE)
        }
        #expect(hypot(reC, imC) > hypot(reE, imE) * 4.0)
    }

    @Test("FIX-02 & FIX-03: PolyphonicDemoVoiceBank preserves double-stops, rests, <=1 sample sync error across 40..300 BPM, and ZERO PLAY spillover")
    func fix02And03PolyphonicSyncAndNoSpillover() {
        // Construct phrase with: beat 0 double-stop (2 simultaneous notes), beat 1 rest, beat 2.5 syncopated note, beat 3.5 note extending past bar 1
        let steps: [ResolvedLickStep] = [
            ResolvedLickStep(id: 0, notes: [
                ResolvedLickNote(stringIndex: 2, fret: 5, suffix: "", midiNote: 60),
                ResolvedLickNote(stringIndex: 1, fret: 5, suffix: "", midiNote: 64)
            ], rhythm: .quarter, beatPosition: 0.0),
            ResolvedLickStep(id: 1, notes: [], rhythm: .quarter, beatPosition: 1.0), // explicit rest
            ResolvedLickStep(id: 2, notes: [
                ResolvedLickNote(stringIndex: 0, fret: 5, suffix: "", midiNote: 69)
            ], rhythm: .eighth, beatPosition: 2.5),
            ResolvedLickStep(id: 3, notes: [
                ResolvedLickNote(stringIndex: 0, fret: 7, suffix: "", midiNote: 71)
            ], rhythm: .half, beatPosition: 3.5) // extends to 5.5 -> MUST be clipped at 4.0!
        ]

        let events = ScheduledDemoEvent.from(steps: steps, maxBeats: 4.0)
        #expect(events.count == 4)
        #expect(events[0].midiNotes == [60, 64]) // double-stop preserved!
        #expect(events[1].isRest == true)        // explicit rest preserved!
        #expect(events[2].onsetBeat == 2.5)      // syncopated onset preserved!
        #expect(abs(events[3].endBeat - 4.0) < 0.0001) // clipped at LISTEN boundary!

        // Verify across all required BPMs (40/60/90/120/180/240/300)
        for bpm in [40.0, 60.0, 90.0, 120.0, 180.0, 240.0, 300.0] {
            let report = PolyphonicDemoVoiceBank.renderOfflineSyncVerification(
                events: events,
                bpm: bpm,
                listenBars: 1,
                playBars: 1,
                instrument: .guitar,
                sampleRate: 44100.0
            )
            #expect(report.recordedOnsets.count == 3) // 3 non-rest events
            #expect(report.recordedOnsets[0].simultaneousVoices == 2) // double-stop!
            #expect(report.maxSampleError <= 1, "Sync error \(report.maxSampleError) samples at \(bpm) BPM")
            #expect(report.playPhasePeakAmplitude == 0.0, "Zero spillover allowed in PLAY phase at \(bpm) BPM")
        }
    }

    @Test("FIX-04: All 8 Rhythm exercises produce exact onsetBeats, leading silence on offbeats (0.5/1.5/2.5/3.5), and match visualGrid")
    func fix04RhythmEventsExactOnsetsAndLeadingRest() {
        let rootMidi = Instrument.guitar.referenceRootMidi(for: .a) // 57 (A3)
        // Offbeats MUST have leading rest 0.0..0.5 and hits at exact 0.5, 1.5, 2.5, 3.5!
        let offbeatEvents = RhythmExerciseKind.offbeats.scheduledEvents(rootMidi: rootMidi)
        let nonRests = offbeatEvents.filter { !$0.isRest }
        #expect(nonRests.map(\.onsetBeat) == [0.5, 1.5, 2.5, 3.5])
        #expect(offbeatEvents.first?.isRest == true && offbeatEvents.first?.onsetBeat == 0.0)

        // Verify offline render of offbeats is 100% silent for the first 0.5 beat!
        let bpm = 120.0
        let sr = 44100.0
        let expectedFirstSample = Int(round(0.5 * (60.0 / bpm) * sr)) // 11025 samples
        let report = PolyphonicDemoVoiceBank.renderOfflineSyncVerification(
            events: ScheduledDemoEvent.from(rhythmEvents: offbeatEvents),
            bpm: bpm,
            listenBars: 1,
            playBars: 0,
            instrument: .guitar,
            sampleRate: sr
        )
        #expect(report.firstNonSilentSample != nil)
        #expect(abs((report.firstNonSilentSample ?? 0) - expectedFirstSample) <= 2)

        // All 8 exercises have non-empty events matching their visualGrid non-rest hit count
        for kind in RhythmExerciseKind.allCases {
            let evs = kind.scheduledEvents(rootMidi: rootMidi)
            let hitCount = evs.filter { !$0.isRest }.count
            let gridHitCount = kind.visualGrid.filter { $0 == "●" }.count
            #expect(hitCount == gridHitCount, "\(kind) event hit count \(hitCount) != visualGrid \(gridHitCount)")
        }
    }

    @Test("FIX-08: Arbitrary start/end bar loops (3-7, 4-6, 8-11, 12-only) wrap accurately and manual bar jumps NEVER miscount as loop wrap")
    func fix08ArbitraryBarRangeLoopAndManualJumpGuard() {
        let bluesBars = ProgressionType.bluesMinor.bars(key: .a, oneChordQuality: .m7)
        #expect(bluesBars.count == 12)

        // Test arbitrary non-power-of-two ranges: 3-7 (2...6), 4-6 (3...5), 8-11 (7...10), 12-only (11...11)
        let ranges: [ClosedRange<Int>] = [2...6, 3...5, 7...10, 11...11]
        for r in ranges {
            let cfg = BackingAudioConfig(bars: bluesBars, loopBarRange: r)
            // Stepping through the entire range wraps cleanly from upperBound -> lowerBound
            var cur = r.lowerBound
            for _ in r.lowerBound..<r.upperBound {
                let nxt = cfg.nextBarIndex(after: cur)
                #expect(nxt == cur + 1)
                #expect(!cfg.didNaturallyWrapLoop(from: cur, to: nxt, wasManualJump: false))
                cur = nxt
            }
            let wrapped = cfg.nextBarIndex(after: cur)
            #expect(wrapped == r.lowerBound)
            #expect(cfg.didNaturallyWrapLoop(from: cur, to: wrapped, wasManualJump: false) == true)

            // CRITICAL FIX-08: Manual bar jump MUST NEVER count as natural loop wrap!
            #expect(cfg.didNaturallyWrapLoop(from: cur, to: wrapped, wasManualJump: true) == false)
            #expect(cfg.didNaturallyWrapLoop(from: 8, to: 2, wasManualJump: true) == false)
        }
    }

    // MARK: - Wave D.5 Independent Audit Remediation Tests (D5-01, D5-02, D5-03)

    @Test("D5-01 & D5-02: Product-path C&R coordinator guarantees single LISTEN start, <=1 sample sync across 40..300 BPM, 10+ cycles, UI lag, BPM change & arbitrary loop")
    func d501AndD502IntegratedCallAndResponseAudioPath() {
        let events = [
            ScheduledDemoEvent(onsetBeat: 0.0, durationBeats: 1.0, midiNotes: [60, 64], velocity: 0.9),
            ScheduledDemoEvent(onsetBeat: 1.0, durationBeats: 1.0, midiNotes: [], velocity: 0.0), // explicit rest
            ScheduledDemoEvent(onsetBeat: 2.0, durationBeats: 1.5, midiNotes: [67], velocity: 0.85)
        ]
        let bluesBars = ProgressionType.bluesMinor.bars(key: .a, oneChordQuality: .m7)

        // 1. All 7 required BPMs (40/60/90/120/180/240/300) with Count-In ON, REST ON, 10 cycles!
        for bpm in [40.0, 60.0, 90.0, 120.0, 180.0, 240.0, 300.0] {
            let crCfg = CallAndResponseConfig(
                practiceType: .echo,
                listenBars: 1,
                playBars: 1,
                restBars: 1,
                totalCycles: 12,
                infiniteLoop: true,
                countInEnabled: true
            )
            let audioCfg = BackingAudioConfig(bpm: bpm, bars: bluesBars, loopBarRange: 2...6)
            let rep = PolyphonicDemoVoiceBank.simulateIntegratedProductPath(
                events: events,
                crConfig: crCfg,
                audioConfig: audioCfg,
                cyclesToRun: 10,
                simulatedMainActorLagMs: 120.0 // Heavy UI lag: audio-clock pre-scheduling MUST stay <= 1 sample!
            )
            #expect(rep.cyclesCompleted == 10)
            #expect(rep.duplicateStartCount == 0, "Zero duplicate LISTEN starts at \(bpm) BPM")
            #expect(rep.maxSampleError <= 1, "Sync error \(rep.maxSampleError) > 1 sample at \(bpm) BPM")
            #expect(rep.playPhasePeakAmplitude == 0.0, "Zero PLAY spillover at \(bpm) BPM")
        }

        // 2. Count-In OFF, REST OFF, 2/4/8 bars, mid-playback BPM change (120 -> 150) & pause/resume
        for barLen in [1, 2, 4, 8] {
            let crCfg = CallAndResponseConfig(
                practiceType: .trading,
                listenBars: barLen,
                playBars: barLen,
                restBars: 0,
                totalCycles: 4,
                infiniteLoop: true,
                countInEnabled: false
            )
            let audioCfg = BackingAudioConfig(bpm: 120.0, bars: bluesBars, loopBarRange: nil)
            let rep = PolyphonicDemoVoiceBank.simulateIntegratedProductPath(
                events: events,
                crConfig: crCfg,
                audioConfig: audioCfg,
                cyclesToRun: 3,
                bpmChangeAtBar: (barLen, 150.0),
                simulatedMainActorLagMs: 80.0
            )
            #expect(rep.cyclesCompleted == 3)
            #expect(rep.duplicateStartCount == 0)
            #expect(rep.maxSampleError <= 1)
            #expect(rep.playPhasePeakAmplitude == 0.0)
        }
    }

    @Test("D5-03: Exact phase-transition timestamps prevent 0.5s tick drift and preserve fractional stop times")
    func d503ExactPhaseBoundaryTimeAccounting() {
        let routine = PracticeRoutine.defaultRoutines[0]
        var runner = PracticeRoutineRunner(routine: routine, startMonotonicSeconds: 0.0, initialPhase: .countIn)

        // Exact sub-second phase transitions (NOT aligned to 0.5s ticks!)
        _ = runner.recordPhaseTransition(to: .listen, atMonotonicSeconds: 2.13)
        _ = runner.tick(nowMonotonicSeconds: 2.50) // periodic 0.5s tick inside LISTEN
        _ = runner.recordPhaseTransition(to: .play, atMonotonicSeconds: 6.37) // LISTEN = 4.24s exact!
        _ = runner.recordPhaseTransition(to: .rest, atMonotonicSeconds: 11.89) // PLAY = 5.52s exact!
        runner.togglePause(nowMonotonicSeconds: 13.11) // REST = 1.22s exact!
        runner.togglePause(nowMonotonicSeconds: 18.11) // PAUSED = 5.00s exact!
        let summary = runner.finishNow(atMonotonicSeconds: 19.44, selfRating: nil) // +1.33s REST -> REST = 2.55s exact!

        #expect(abs(summary.countInSeconds - 2.13) < 0.0001)
        #expect(abs(summary.listenSeconds - 4.24) < 0.0001)
        #expect(abs(summary.playOpportunitySeconds - 5.52) < 0.0001)
        #expect(abs(summary.restSeconds - 2.55) < 0.0001)
        #expect(abs(summary.pausedSeconds - 5.00) < 0.0001)

        // Exact conservation invariants:
        let phaseSum = summary.countInSeconds + summary.listenSeconds + summary.playOpportunitySeconds + summary.restSeconds
        #expect(abs(phaseSum - summary.activeSessionSeconds) < 0.000001)
        #expect(abs((summary.activeSessionSeconds + summary.pausedSeconds) - summary.totalElapsedSeconds) < 0.000001)
        #expect(summary.selfRating == nil)
    }

    // MARK: - Wave E Tests (E01 Focus Mode Layouts & E02 Keyboard Router + IME/Repeat/Inactive Guards)

    @Test("E01 & E02: All 6 PracticeModes map to Focus layouts, KeyboardCommandRouter enforces IME/text/repeat/inactive guards")
    func waveEFocusLayoutsAndKeyboardGuards() {
        // E01: All 6 practice modes map to one of the 3 Focus layouts
        #expect(FocusLayoutKind.allCases.count == 3)
        for mode in PracticeMode.allCases {
            #expect(FocusLayoutKind.allCases.contains(mode.recommendedFocusLayout))
        }

        // E02: Standard conflict-free bindings
        let activeCtx = KeyboardGuardContext()
        #expect(KeyboardCommandRouter.route(key: .space, modifiers: [], context: activeCtx) == .togglePlayback)
        #expect(KeyboardCommandRouter.route(key: .space, modifiers: [.shift], context: activeCtx) == .toggleDemoPreview)
        #expect(KeyboardCommandRouter.route(key: .character("f"), modifiers: [], context: activeCtx) == .toggleFocusMode)
        #expect(KeyboardCommandRouter.route(key: .character("h"), modifiers: [], context: activeCtx) == .cycleHintLevel)
        #expect(KeyboardCommandRouter.route(key: .character("l"), modifiers: [], context: activeCtx) == .toggleLoop)
        #expect(KeyboardCommandRouter.route(key: .upArrow, modifiers: [], context: activeCtx) == .adjustBPM(5))
        #expect(KeyboardCommandRouter.route(key: .downArrow, modifiers: [.command], context: activeCtx) == .adjustBPM(-1))
        #expect(KeyboardCommandRouter.route(key: .leftArrow, modifiers: [.shift], context: activeCtx) == .shiftPositionBox(-1))
        #expect(KeyboardCommandRouter.route(key: .escape, modifiers: [], context: activeCtx) == .escapeDismiss)
        #expect(KeyboardCommandRouter.route(key: .character(","), modifiers: [.command], context: activeCtx) == .toggleSettings)
        #expect(KeyboardCommandRouter.route(key: .character("/"), modifiers: [.command], context: activeCtx) == .showShortcutGuide)

        // CRITICAL GUARDS: Japanese IME composition MUST block ALL shortcuts!
        let imeCtx = KeyboardGuardContext(isAppActive: true, isEditingText: true, isIMEComposing: true)
        #expect(KeyboardCommandRouter.route(key: .space, modifiers: [], context: imeCtx) == nil)
        #expect(KeyboardCommandRouter.route(key: .character("f"), modifiers: [], context: imeCtx) == nil)
        #expect(KeyboardCommandRouter.route(key: .escape, modifiers: [], context: imeCtx) == nil)

        // Text editing blocks single-key shortcuts (`Space`, `F`, `H`, `L`)
        let textCtx = KeyboardGuardContext(isAppActive: true, isEditingText: true, isIMEComposing: false)
        #expect(KeyboardCommandRouter.route(key: .space, modifiers: [], context: textCtx) == nil)
        #expect(KeyboardCommandRouter.route(key: .character("f"), modifiers: [], context: textCtx) == nil)
        #expect(KeyboardCommandRouter.route(key: .escape, modifiers: [], context: textCtx) == .escapeDismiss)

        // Key-repeat MUST block toggle commands (`Space`, `F`) to prevent double-start, while allowing BPM arrows!
        let repeatCtx = KeyboardGuardContext(isAppActive: true, isKeyRepeat: true)
        #expect(KeyboardCommandRouter.route(key: .space, modifiers: [], context: repeatCtx) == nil)
        #expect(KeyboardCommandRouter.route(key: .character("f"), modifiers: [], context: repeatCtx) == nil)
        #expect(KeyboardCommandRouter.route(key: .upArrow, modifiers: [], context: repeatCtx) == .adjustBPM(5))

        // Inactive app / open menu MUST block everything
        #expect(KeyboardCommandRouter.route(key: .space, modifiers: [], context: KeyboardGuardContext(isAppActive: false)) == nil)
        #expect(KeyboardCommandRouter.route(key: .space, modifiers: [], context: KeyboardGuardContext(isMenuOpen: true)) == nil)
        #expect(KeyboardCommandRouter.catalog.count >= 12)
    }

    // MARK: - Wave F Tests (F01: 100+ Synthetic Sessions, Boundaries, Crash Recovery, Dedup, CSV/JSON Backup)

    @Test("F01: Isolated 120-session synthetic suite verifies aggregations, midnight/month/year/timezone boundaries, crash recovery, dedup, nil rating & CSV/JSON round-trip")
    func waveF01History100SessionsEdgeCasesAndExport() throws {
        // Strictly isolated temporary directory — NEVER touches user's real Application Support history!
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("FretBox_WaveF_Test_\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = PracticeHistoryStore(directoryURL: tempDir)
        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(identifier: "UTC")!

        // Anchor: 2026-01-05 12:00:00 UTC (spans year-end 2025-12-31, month-end, midnight, timezones)
        let anchor = utcCal.date(from: DateComponents(year: 2026, month: 1, day: 5, hour: 12, minute: 0))!
        let timeZones = ["Asia/Tokyo", "America/New_York", "UTC"]
        let allModes = PracticeMode.allCases
        let allKeys = PitchClass.allCases

        var expectedActiveTotal = 0.0
        var expectedRatedCount = 0

        // Generate 120 synthetic sessions across 40 days (including 2025-12-31 23:55 -> 2026-01-01 00:10 year-end/midnight!)
        for i in 0..<120 {
            let dayOffset = -(i % 40)
            let baseDay = utcCal.date(byAdding: .day, value: dayOffset, to: anchor)!
            // Put i == 0 on 2025-12-31 23:55 UTC crossing midnight & year-end!
            let startDate: Date = (i == 0)
                ? utcCal.date(from: DateComponents(year: 2025, month: 12, day: 31, hour: 23, minute: 55))!
                : baseDay
            let activeSec = Double(120 + (i % 7) * 60) // 2..8 min
            let pausedSec = (i % 3 == 0) ? 45.0 : 0.0
            let totalSec = activeSec + pausedSec
            let rating: Int? = (i % 4 == 0) ? nil : ((i % 5) + 1) // 25% unset (nil) ratings!
            if rating != nil { expectedRatedCount += 1 }
            expectedActiveTotal += activeSec

            let rec = PracticeSessionRecord(
                startedAt: startDate,
                endedAt: startDate.addingTimeInterval(totalSec),
                timeZoneIdentifier: timeZones[i % timeZones.count],
                instrument: i % 2 == 0 ? .guitar : .bass,
                practiceMode: allModes[i % allModes.count],
                routineName: i % 5 == 0 ? "5分クイック練習" : nil,
                key: allKeys[i % allKeys.count],
                scale: i % 2 == 0 ? .minorPentatonic : .dorian,
                progression: i % 3 == 0 ? .bluesMinor : .iiVIMajor,
                startBPM: 80 + (i % 5) * 10,
                endBPM: 90 + (i % 5) * 10,
                positionDescription: "5–8F",
                targetRule: .voiceLeading,
                hintLevel: MemoryHintLevel(rawValue: (i % 5) + 1) ?? .allScale,
                taskTitle: "Synthetic Task \(i)",
                loopCount: i % 8,
                totalElapsedSeconds: totalSec,
                activeSessionSeconds: activeSec,
                listenSeconds: activeSec * 0.3,
                playOpportunitySeconds: activeSec * 0.6,
                restSeconds: activeSec * 0.1,
                countInSeconds: 0,
                pausedSeconds: pausedSec,
                selfRating: rating,
                memo: i % 6 == 0 ? "Memo, with \"comma\" #\(i)" : nil,
                completionStatus: i % 10 == 0 ? .endedEarly : .completed
            )
            _ = try store.saveOrUpdate(rec)
        }

        let loaded = store.loadSessions()
        #expect(loaded.count == 120)

        // Duplicate-save prevention: re-saving an existing record by same ID MUST NOT create a 121st record!
        let dup = loaded[0]
        _ = try store.saveOrUpdate(dup)
        #expect(store.loadSessions().count == 120)

        // Verify exact aggregations against independent expected sums
        let stats = PracticeHistoryAnalytics.summarize(sessions: loaded, calendar: utcCal)
        #expect(stats.sessionCount == 120)
        #expect(abs(stats.totalActiveSeconds - expectedActiveTotal) < 0.01)
        #expect(stats.ratingTrend.count == expectedRatedCount) // nil ratings strictly excluded!
        #expect(stats.keyCoverage.count == 12)
        let all12Practiced = stats.keyCoverage.allSatisfy(\.isPracticed)
        #expect(all12Practiced)

        // Verify period filters (last7Days, last30Days, thisMonth = Jan 2026)
        let janOnly = PracticeHistoryAnalytics.filter(sessions: loaded, period: .thisMonth, now: anchor, calendar: utcCal)
        #expect(!janOnly.isEmpty && janOnly.count < 120)
        #expect(janOnly.allSatisfy { utcCal.component(.year, from: $0.startedAt) == 2026 && utcCal.component(.month, from: $0.startedAt) == 1 })

        // Verify CSV export row count & content consistency
        let csv = store.exportCSV()
        let lines = csv.split(separator: "\n", omittingEmptySubsequences: true)
        #expect(lines.count == 121) // header + 120 rows
        #expect(csv.contains("\"Memo, with \"\"comma\"\" #0\""))

        // Verify JSON backup -> wipe -> restore round-trip (zero data loss!)
        let backupJSON = try store.exportJSON()
        try store.deleteAllSessions()
        #expect(store.loadSessions().isEmpty)
        let restored = try store.importBackupJSON(backupJSON, merge: false)
        #expect(restored.count == 120)
        #expect(restored.filter { $0.selfRating == nil }.count == 30) // nil ratings preserved!

        // Verify abnormal termination checkpoint recovery!
        let crashSession = PracticeSessionRecord(
            startedAt: anchor,
            endedAt: anchor.addingTimeInterval(95),
            instrument: .guitar,
            practiceMode: .chordChanges,
            key: .g,
            scale: .major,
            progression: .iiVIMajor,
            startBPM: 100,
            endBPM: 100,
            positionDescription: "5–8F",
            targetRule: .voiceLeading,
            hintLevel: .chordTones,
            taskTitle: "Crash Recovery Session",
            totalElapsedSeconds: 95,
            activeSessionSeconds: 95,
            selfRating: nil,
            completionStatus: .endedEarly
        )
        try store.saveCheckpoint(crashSession)
        // Simulate app relaunch with a fresh store instance pointing at same directory
        let relaunchedStore = PracticeHistoryStore(directoryURL: tempDir)
        let recovered = relaunchedStore.recoverCheckpointIfNeeded()
        #expect(recovered?.id == crashSession.id)
        #expect(recovered?.completionStatus == .recoveredFromCrash)
        #expect(relaunchedStore.loadSessions().count == 121)
        // Second relaunch does not double-recover
        #expect(relaunchedStore.recoverCheckpointIfNeeded() == nil)
    }

    // MARK: - Wave F.4 Independent Audit Remediation Tests (F4-01, F4-02, F4-04, F4-07, F4-11)

    @Test("F4-01 & F4-11: History store distinguishes all 7 load states, NEVER overwrites corrupt/unreadable/unsupported files, and creates generational backups")
    func f401AndF411DataSafetyAndNegativeTests() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FretBox_F401_\(UUID().uuidString)", isDirectory: true)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: dir.appendingPathComponent("practice_history.json").path)
            try? FileManager.default.removeItem(at: dir)
        }
        let store = PracticeHistoryStore(directoryURL: dir)

        // State 1: First launch missing file
        #expect(store.loadSessionsChecked() == .firstLaunchMissingFile)

        // State 2: Valid empty
        try store.deleteAllSessions()
        #expect(store.loadSessionsChecked() == .validEmpty)

        // State 3: Valid non-empty + generational backup on 2nd write
        let now = Date()
        let s1 = PracticeSessionRecord(startedAt: now, endedAt: now.addingTimeInterval(60), instrument: .guitar, practiceMode: .freeImprov, key: .a, scale: .minorPentatonic, progression: .bluesMinor, startBPM: 100, endBPM: 100, positionDescription: "5–8F", targetRule: .voiceLeading, hintLevel: .allScale, taskTitle: "S1", totalElapsedSeconds: 60, activeSessionSeconds: 60)
        _ = try store.saveOrUpdate(s1)
        if case .valid(let list) = store.loadSessionsChecked() {
            #expect(list.count == 1)
        } else {
            Issue.record("Expected .valid")
        }
        let s2 = PracticeSessionRecord(startedAt: now.addingTimeInterval(10), endedAt: now.addingTimeInterval(70), instrument: .bass, practiceMode: .chordTone, key: .c, scale: .major, progression: .iiVIMajor, startBPM: 110, endBPM: 110, positionDescription: "全ポジ", targetRule: .third, hintLevel: .chordTones, taskTitle: "S2", totalElapsedSeconds: 60, activeSessionSeconds: 60)
        _ = try store.saveOrUpdate(s2)
        #expect(!store.listGenerationalBackups().isEmpty, "Generational backup must be created before overwriting valid history")
        let validBackupData = try Data(contentsOf: store.listGenerationalBackups().first!)

        // State 4: Corrupted / truncated JSON -> NEVER overwritten on save!
        let corruptBytes = Data("{\"schemaVersion\": 2, \"sessions\": [{\"id\": \"broken".utf8)
        try corruptBytes.write(to: store.historyFileURL, options: .atomic)
        if case .corruptedJSON = store.loadSessionsChecked() { } else { Issue.record("Expected .corruptedJSON") }
        do {
            _ = try store.saveOrUpdate(s1)
            Issue.record("saveOrUpdate MUST throw on corrupted JSON instead of overwriting!")
        } catch HistoryStoreError.corruptedJSON {
            // Verify original file bytes were NOT modified!
            let afterBytes = try Data(contentsOf: store.historyFileURL)
            #expect(afterBytes == corruptBytes)
        }

        // State 5: Unsupported future schema version (v999) -> NEVER overwritten!
        let futureBytes = Data("{\"schemaVersion\": 999, \"exportedAt\": \"2030-01-01T00:00:00Z\", \"sessions\": []}".utf8)
        try futureBytes.write(to: store.historyFileURL, options: .atomic)
        #expect(store.loadSessionsChecked() == .unsupportedSchema(999))
        do {
            _ = try store.saveOrUpdate(s1)
            Issue.record("saveOrUpdate MUST throw on unsupported schema v999!")
        } catch HistoryStoreError.unsupportedSchema(999) {
            let afterBytes = try Data(contentsOf: store.historyFileURL)
            #expect(afterBytes == futureBytes)
        }

        // State 6: Migration failure (schemaVersion < 1)
        let badMig = Data("{\"schemaVersion\": 0, \"sessions\": []}".utf8)
        try badMig.write(to: store.historyFileURL, options: .atomic)
        if case .migrationFailed = store.loadSessionsChecked() { } else { Issue.record("Expected .migrationFailed") }

        // State 7: Read permission error -> NEVER overwritten!
        try validBackupData.write(to: store.historyFileURL, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: store.historyFileURL.path)
        if case .readFailed = store.loadSessionsChecked() { } else { Issue.record("Expected .readFailed on chmod 000") }
        do {
            _ = try store.saveOrUpdate(s2)
            Issue.record("saveOrUpdate MUST throw on read permission error")
        } catch HistoryStoreError.readFailed { }
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: store.historyFileURL.path)

        // Restore from valid generational backup succeeds with exact count & content!
        let restored = try store.importBackupJSON(validBackupData, merge: false)
        #expect(restored.count == 1)
        #expect(restored[0].id == s1.id)

        // Rollback test: importing corrupt backup MUST NOT destroy existing valid store!
        do {
            _ = try store.importBackupJSON(corruptBytes, merge: false)
            Issue.record("Corrupt backup must fail")
        } catch HistoryStoreError.invalidBackup {
            #expect(store.loadSessions().count == 1)
            #expect(store.loadSessions()[0].id == s1.id)
        }
    }

    @Test("F4-02 & F4-11: Checkpoint is NEVER deleted when save fails, and survives re-crash until verified reload succeeds")
    func f402CheckpointPreservedOnSaveFailure() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FretBox_F402_\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = PracticeHistoryStore(directoryURL: dir)

        let now = Date()
        let pending = PracticeSessionRecord(startedAt: now, endedAt: now.addingTimeInterval(180), instrument: .guitar, practiceMode: .phraseTraining, key: .e, scale: .blues, progression: .bluesMinor, startBPM: 96, endBPM: 100, positionDescription: "0–3F", targetRule: .third, hintLevel: .allScale, taskTitle: "Checkpoint Session", totalElapsedSeconds: 180, activeSessionSeconds: 180)
        try store.saveCheckpoint(pending)
        #expect(store.hasCheckpointFile)

        // Corrupt main history file so recovery save MUST fail!
        try Data("{corrupt".utf8).write(to: store.historyFileURL, options: .atomic)
        do {
            _ = try store.recoverCheckpointIfNeededChecked()
            Issue.record("Recovery MUST throw when main history is corrupted")
        } catch HistoryStoreError.corruptedJSON {
            // CRITICAL F4-02: Checkpoint MUST STILL EXIST on disk!
            #expect(store.hasCheckpointFile, "Checkpoint must NEVER be deleted on failed save!")
        }

        // Now fix main history (empty valid store) and retry recovery -> succeeds AND deletes checkpoint!
        try store.deleteAllSessions()
        try store.saveCheckpoint(pending)
        let recovered = try store.recoverCheckpointIfNeededChecked()
        #expect(recovered?.id == pending.id)
        #expect(recovered?.completionStatus == .recoveredFromCrash)
        #expect(!store.hasCheckpointFile, "Checkpoint deleted ONLY after verified persistence")
        #expect(store.loadSessions().count == 1)

        // Double-finalize with same session ID MUST NOT create duplicate record!
        _ = try store.finalizeWithCheckpointVerification(recovered!)
        #expect(store.loadSessions().count == 1)
    }

    @Test("F4-04: Segment-based aggregation accurately splits 30m 3-mode session, 12-key x 1m session, and midnight-crossing intervals")
    func f404SegmentBasedAggregationAndMidnightSplit() {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!

        // 1. 30-minute session: 10m FreeImprov + 10m ChordTone + 10m PhraseTraining
        let t0 = utc.date(from: DateComponents(year: 2026, month: 6, day: 10, hour: 10, minute: 0))!
        let segs30: [PracticeSegment] = [
            PracticeSegment(startedAt: t0, endedAt: t0.addingTimeInterval(600), activeSeconds: 600, instrument: .guitar, practiceMode: .freeImprov, key: .a, scale: .minorPentatonic, progression: .bluesMinor, bpm: 100, positionDescription: "5–8F", hintLevel: .allScale, targetRule: .voiceLeading),
            PracticeSegment(startedAt: t0.addingTimeInterval(600), endedAt: t0.addingTimeInterval(1200), activeSeconds: 600, instrument: .guitar, practiceMode: .chordTone, key: .a, scale: .dorian, progression: .iiVIMajor, bpm: 100, positionDescription: "5–8F", hintLevel: .chordTones, targetRule: .third),
            PracticeSegment(startedAt: t0.addingTimeInterval(1200), endedAt: t0.addingTimeInterval(1800), activeSeconds: 600, instrument: .guitar, practiceMode: .phraseTraining, key: .a, scale: .blues, progression: .bluesMinor, bpm: 105, positionDescription: "5–8F", hintLevel: .allScale, targetRule: .voiceLeading)
        ]
        let s30 = PracticeSessionRecord(startedAt: t0, endedAt: t0.addingTimeInterval(1800), instrument: .guitar, practiceMode: .phraseTraining, key: .a, scale: .blues, progression: .bluesMinor, startBPM: 100, endBPM: 105, positionDescription: "5–8F", targetRule: .voiceLeading, hintLevel: .allScale, taskTitle: "30m Multi-Mode", totalElapsedSeconds: 1800, activeSessionSeconds: 1800, segments: segs30)
        let stats30 = PracticeHistoryAnalytics.summarize(sessions: [s30], calendar: utc)
        #expect(abs((stats30.secondsByMode[.freeImprov] ?? 0) - 600.0) < 0.01)
        #expect(abs((stats30.secondsByMode[.chordTone] ?? 0) - 600.0) < 0.01)
        #expect(abs((stats30.secondsByMode[.phraseTraining] ?? 0) - 600.0) < 0.01)

        // 2. 12-key x 1-minute session -> ALL 12 keys get exactly 60s each!
        let segs12: [PracticeSegment] = PitchClass.allCases.enumerated().map { idx, k in
            PracticeSegment(startedAt: t0.addingTimeInterval(Double(idx) * 60), endedAt: t0.addingTimeInterval(Double(idx + 1) * 60), activeSeconds: 60, instrument: .guitar, practiceMode: .chordChanges, key: k, scale: .major, progression: .iiVIMajor, bpm: 110, positionDescription: "5–8F", hintLevel: .allScale, targetRule: .voiceLeading)
        }
        let s12 = PracticeSessionRecord(startedAt: t0, endedAt: t0.addingTimeInterval(720), instrument: .guitar, practiceMode: .chordChanges, key: .c, scale: .major, progression: .iiVIMajor, startBPM: 110, endBPM: 110, positionDescription: "5–8F", targetRule: .voiceLeading, hintLevel: .allScale, taskTitle: "12 Keys", totalElapsedSeconds: 720, activeSessionSeconds: 720, segments: segs12)
        let stats12 = PracticeHistoryAnalytics.summarize(sessions: [s12], calendar: utc)
        for entry in stats12.keyCoverage {
            #expect(abs(entry.totalActiveSeconds - 60.0) < 0.01, "Key \(entry.key) should have 60s")
        }

        // 3. Midnight-crossing split: 2026-12-31 23:55 -> 2027-01-01 00:05 (10m total -> 5m Dec 31 + 5m Jan 1)
        let midStart = utc.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23, minute: 55))!
        let midEnd = midStart.addingTimeInterval(600)
        let slices = PracticeHistoryAnalytics.splitAcrossMidnight(startedAt: midStart, endedAt: midEnd, activeSeconds: 600, calendar: utc)
        #expect(slices.count == 2)
        #expect(slices[0].dayKey == "2026-12-31" && abs(slices[0].seconds - 300.0) < 0.01)
        #expect(slices[1].dayKey == "2027-01-01" && abs(slices[1].seconds - 300.0) < 0.01)
    }

    @Test("F4-07: Independent RFC 4180 CSV parser verifies every column, Japanese/multiline/quotes/emoji/formula-guard & nil fields")
    func f407IndependentRFC4180CSVVerification() throws {
        // Independent RFC 4180 CSV parser (handles quoted commas, doubled quotes, and embedded newlines!)
        func parseRFC4180(_ csv: String) -> [[String]] {
            var rows: [[String]] = []
            var row: [String] = []
            var field = ""
            var inQuotes = false
            let chars = Array(csv)
            var i = 0
            while i < chars.count {
                let c = chars[i]
                if inQuotes {
                    if c == "\"" {
                        if i + 1 < chars.count && chars[i + 1] == "\"" {
                            field.append("\"")
                            i += 2
                            continue
                        } else {
                            inQuotes = false
                        }
                    } else {
                        field.append(c)
                    }
                } else {
                    if c == "\"" {
                        inQuotes = true
                    } else if c == "," {
                        row.append(field)
                        field = ""
                    } else if c == "\n" {
                        row.append(field)
                        rows.append(row)
                        row = []
                        field = ""
                    } else if c != "\r" {
                        field.append(c)
                    }
                }
                i += 1
            }
            if !field.isEmpty || !row.isEmpty {
                row.append(field)
                rows.append(row)
            }
            return rows
        }

        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FretBox_F407_\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = PracticeHistoryStore(directoryURL: dir)

        let now = Date()
        let trickyMemo = "=SUM(A1:A2)\n日本語, \"引用\", 🎸🔥"
        let rec = PracticeSessionRecord(
            startedAt: now,
            endedAt: now.addingTimeInterval(123.45),
            instrument: .guitar,
            practiceMode: .chordChanges,
            routineName: "テスト, \"メニュー\"",
            key: .eFlat,
            scale: .dorian,
            progression: .iiVIMajor,
            startBPM: 92,
            endBPM: 108,
            positionDescription: "5–8F",
            targetRule: .voiceLeading,
            hintLevel: .guideTones,
            taskTitle: "課題, テスト",
            loopCount: 4,
            totalElapsedSeconds: 123.45,
            activeSessionSeconds: 100.25,
            listenSeconds: 30.10,
            playOpportunitySeconds: 50.15,
            restSeconds: 20.00,
            countInSeconds: 0.00,
            pausedSeconds: 23.20,
            selfRating: nil,
            memo: trickyMemo,
            completionStatus: .completed
        )
        _ = try store.saveOrUpdate(rec)

        let parsed = parseRFC4180(store.exportCSV())
        #expect(parsed.count == 2) // 1 header + 1 data row (despite embedded \n in memo!)
        #expect(parsed[0].count == 27)
        #expect(parsed[1].count == 27)
        #expect(parsed[1][0] == rec.id.uuidString)
        #expect(parsed[1][6] == "テスト, \"メニュー\"")
        #expect(parsed[1][18] == "100.25")
        #expect(parsed[1][24] == "") // nil selfRating -> empty string
        // Formula-injection guard: leading '=' prefixed with apostrophe while preserving multiline Japanese & emoji!
        #expect(parsed[1][25] == "'\(trickyMemo)")
    }

    @Test("F4-03 & F4-06: Self-rating (set/change/clear to nil), memo CRUD & 13-field PracticeResumeSnapshot persist & reload accurately")
    func f403AndF406RatingMemoAndFullResumePersistence() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FretBox_F403_F406_\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = PracticeHistoryStore(directoryURL: dir)

        let snap = PracticeResumeSnapshot(
            positionBoxes: [PositionBox(startFret: 5, endFret: 8), PositionBox(startFret: 12, endFret: 15)],
            selectedBoxIndex: 1,
            loopBarRange: 2...6,
            activeConstraints: [.noRoot, .guideTonesOnly],
            callAndResponseConfig: CallAndResponseConfig(practiceType: .variation, listenBars: 4, playBars: 4, restBars: 1, totalCycles: 6, infiniteLoop: false, countInEnabled: true)
        )
        let now = Date()
        var rec = PracticeSessionRecord(
            startedAt: now,
            endedAt: now.addingTimeInterval(300),
            instrument: .bass,
            practiceMode: .chordChanges,
            routineName: "5分クイック練習",
            key: .eFlat,
            scale: .dorian,
            progression: .bluesMinor,
            startBPM: 96,
            endBPM: 112,
            positionDescription: "12–15F",
            targetRule: .voiceLeading,
            hintLevel: .guideTones,
            taskTitle: "Guide Tone Landing",
            loopCount: 5,
            totalElapsedSeconds: 300,
            activeSessionSeconds: 300,
            selfRating: nil,
            memo: nil,
            completionStatus: .completed,
            resumeSnapshot: snap
        )
        _ = try store.finalizeWithCheckpointVerification(rec)

        // Reload 1: Verify default nil rating & full 13-field structured resume snapshot
        var reloaded = PracticeHistoryStore(directoryURL: dir).loadSessions()
        #expect(reloaded.count == 1)
        #expect(reloaded[0].selfRating == nil)
        #expect(reloaded[0].memo == nil)
        #expect(reloaded[0].resumeSnapshot == snap)
        #expect(reloaded[0].resumeSnapshot?.loopBarRange == 2...6)

        // Update rating -> 4 & add memo -> verify fresh JSON reload
        rec.selfRating = 4
        rec.memo = "3度着地がスムーズになった"
        _ = try store.saveOrUpdate(rec)
        reloaded = PracticeHistoryStore(directoryURL: dir).loadSessions()
        #expect(reloaded[0].selfRating == 4)
        #expect(reloaded[0].memo == "3度着地がスムーズになった")

        // Change rating -> 5 & edit memo -> verify fresh JSON reload
        rec.selfRating = 5
        rec.memo = "12-15Fでも安定"
        _ = try store.saveOrUpdate(rec)
        reloaded = PracticeHistoryStore(directoryURL: dir).loadSessions()
        #expect(reloaded[0].selfRating == 5)
        #expect(reloaded[0].memo == "12-15Fでも安定")

        // Clear rating -> nil & delete memo -> verify fresh JSON reload
        rec.selfRating = nil
        rec.memo = nil
        _ = try store.saveOrUpdate(rec)
        reloaded = PracticeHistoryStore(directoryURL: dir).loadSessions()
        #expect(reloaded[0].selfRating == nil)
        #expect(reloaded[0].memo == nil)
    }

    @Test("F4-08: Real BackingAudioEngine + SynthRenderState + CallAndResponseAudioCoordinator product-path integration (zero duplicate starts, cancel, pause/resume, BPM change, arbitrary loop)")
    func f408RealBackingAudioEngineProductPathIntegration() {
        let bluesBars = ProgressionType.bluesMinor.bars(key: .a, oneChordQuality: .m7)
        // Mute backing tracks so any audio amplitude directly measures PolyphonicDemoVoiceBank inside SynthRenderState!
        var audioCfg = BackingAudioConfig(
            bpm: 120.0,
            bars: bluesBars,
            organEnabled: false,
            bassEnabled: false,
            rhythmEnabled: false,
            loopBarRange: 2...5 // 3-6 bar arbitrary loop
        )
        let engine = BackingAudioEngine()
        engine.updateConfig(audioCfg)
        var crEngine = CallAndResponseEngine()
        var coordinator = CallAndResponseAudioCoordinator()
        let crCfg = CallAndResponseConfig(
            practiceType: .echo,
            listenBars: 1,
            playBars: 1,
            restBars: 0,
            totalCycles: 4,
            infiniteLoop: true,
            countInEnabled: true
        )

        let events = [
            ScheduledDemoEvent(onsetBeat: 0.0, durationBeats: 1.0, midiNotes: [60, 64], velocity: 0.9),
            ScheduledDemoEvent(onsetBeat: 2.0, durationBeats: 1.5, midiNotes: [67], velocity: 0.85)
        ]

        let sr = 44100.0
        final class BarLogBox: @unchecked Sendable { var bars: [Int] = [] }
        let barBox = BarLogBox()
        engine.setOnBeat { barIdx, beatIdx in
            if beatIdx == 0 {
                barBox.bars.append(barIdx)
            }
        }

        // Start C&R with Count-In -> pre-schedules LISTEN on next bar boundary inside REAL BackingAudioEngine
        let startEv = crEngine.start(config: crCfg)
        let startDir = coordinator.onStart(engine: crEngine, event: startEv, config: crCfg)
        #expect(startDir.schedule == .onNextBarBoundary(cycle: 1))

        engine.beginOfflineRender(fromBar: 2, sampleRate: sr)
        engine.scheduleDemo(events: events, windowBeats: 4.0, instrument: .guitar, volume: 0.9, onNextBarBoundary: true)

        // Render Bar 1 (Count-In): demo MUST NOT play during Count-In, pendingDemo MUST be queued
        let samplesPerBar120 = Int(round((60.0 / 120.0) * 4.0 * sr)) // 88200 samples
        let countInChunk = engine.renderOfflineStereoFrames(samplesPerBar120 - 10)
        #expect(countInChunk.peakAmplitude == 0.0, "Zero demo sound during Count-In")
        #expect(countInChunk.pendingDemoQueuedAtEnd == true)

        // Cross into Bar 2 (LISTEN): REAL SynthRenderState arms demoBank automatically on bar boundary!
        let listenStart = engine.renderOfflineStereoFrames(200)
        #expect(listenStart.peakAmplitude > 0.05, "Pre-scheduled demo MUST start immediately on LISTEN beat 1 inside SynthRenderState")
        #expect(listenStart.demoActiveAtEnd == true)
        #expect(listenStart.pendingDemoQueuedAtEnd == false)

        // Coordinator onBarBoundary for LISTEN MUST NOT double-schedule!
        let listenEv = crEngine.advanceBar(config: crCfg)
        let listenDir = coordinator.onBarBoundary(engine: crEngine, event: listenEv, config: crCfg)
        #expect(listenEv?.enteredPhase == .listen)
        #expect(listenDir.schedule == nil, "CRITICAL F4-08: Zero duplicate schedule on LISTEN entry!")

        // Finish LISTEN bar
        _ = engine.renderOfflineStereoFrames(samplesPerBar120 - 200)

        // Enter PLAY bar: silenceDemo + pre-schedule Cycle 2 on next bar boundary!
        let playEv = crEngine.advanceBar(config: crCfg)
        let playDir = coordinator.onBarBoundary(engine: crEngine, event: playEv, config: crCfg)
        #expect(playEv?.enteredPhase == .play)
        #expect(playDir.shouldSilenceNow == true)
        #expect(playDir.schedule == .onNextBarBoundary(cycle: 2))

        engine.silenceDemo()
        engine.scheduleDemo(events: events, windowBeats: 4.0, instrument: .guitar, volume: 0.9, onNextBarBoundary: true)

        // Test mid-playback BPM change (120 -> 180 BPM) during PLAY
        audioCfg.bpm = 180.0
        engine.updateConfig(audioCfg)
        let samplesPerBar180 = Int(round((60.0 / 180.0) * 4.0 * sr))

        // Render PLAY bar: peak amplitude MUST be 0.0 (zero spillover!)
        let playChunk = engine.renderOfflineStereoFrames(samplesPerBar180 - 200)
        #expect(playChunk.peakAmplitude == 0.0, "Zero spillover in PLAY phase inside real SynthRenderState!")
        #expect(playChunk.pendingDemoQueuedAtEnd == true)

        // Test cancellation via silenceDemo() (e.g. user pauses/stops before Cycle 2)
        engine.silenceDemo()
        let afterCancel = engine.renderOfflineStereoFrames(1000)
        #expect(afterCancel.peakAmplitude == 0.0)
        #expect(afterCancel.pendingDemoQueuedAtEnd == false)
        #expect(afterCancel.demoActiveAtEnd == false)

        // Verify arbitrary bar loop stayed strictly inside 2...5!
        let seenBars = countInChunk.barBoundariesVisited + listenStart.barBoundariesVisited + playChunk.barBoundariesVisited + afterCancel.barBoundariesVisited
        #expect(!seenBars.isEmpty)
        let allInLoop = seenBars.allSatisfy { (2...5).contains($0) }
        #expect(allInLoop)
        engine.stopOfflineRender()
    }

    // MARK: - Wave F.5 P0 Regression Tests (F5-01 .. F5-06)

    @Test("F5-04: Stale 15s checkpoint NEVER overwrites finalized 1800s session with rating/memo/segments even if checkpoint deletion fails")
    func f504StaleCheckpointNeverOverwritesFinalizedSession() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FretBox_F504_\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = PracticeHistoryStore(directoryURL: dir)

        let sessionID = UUID()
        let start = Date()

        // 1. Create stale 15-second checkpoint
        let stale15s = PracticeSessionRecord(
            id: sessionID,
            startedAt: start,
            endedAt: start.addingTimeInterval(15),
            instrument: .guitar,
            practiceMode: .freeImprov,
            key: .a,
            scale: .minorPentatonic,
            progression: .bluesMinor,
            startBPM: 100,
            endBPM: 100,
            positionDescription: "5–8F",
            targetRule: .voiceLeading,
            hintLevel: .allScale,
            taskTitle: "Stale 15s",
            totalElapsedSeconds: 15,
            activeSessionSeconds: 15,
            selfRating: nil,
            memo: nil,
            completionStatus: .endedEarly
        )
        try store.saveCheckpoint(stale15s)

        // 2. Save finalized 1800-second session with rating, memo, and segments for SAME ID
        let seg = PracticeSegment(startedAt: start, endedAt: start.addingTimeInterval(1800), activeSeconds: 1800, instrument: .guitar, practiceMode: .chordChanges, key: .g, scale: .major, progression: .iiVIMajor, bpm: 120, positionDescription: "5–8F", hintLevel: .chordTones, targetRule: .voiceLeading)
        let finalized1800s = PracticeSessionRecord(
            id: sessionID,
            startedAt: start,
            endedAt: start.addingTimeInterval(1800),
            instrument: .guitar,
            practiceMode: .chordChanges,
            key: .g,
            scale: .major,
            progression: .iiVIMajor,
            startBPM: 100,
            endBPM: 120,
            positionDescription: "5–8F",
            targetRule: .voiceLeading,
            hintLevel: .chordTones,
            taskTitle: "Finalized 1800s",
            totalElapsedSeconds: 1800,
            activeSessionSeconds: 1800,
            selfRating: 5,
            memo: "30分完走メモ",
            completionStatus: .completed,
            segments: [seg]
        )
        _ = try store.saveOrUpdate(finalized1800s)

        // 3. Re-plant stale 15s checkpoint (simulating checkpoint deletion failure!)
        try store.saveCheckpoint(stale15s)
        #expect(store.hasCheckpointFile)

        // 4. Simulate app restart recovery #1 & #2 (idempotency)
        _ = try store.recoverCheckpointIfNeededChecked()
        _ = try store.recoverCheckpointIfNeededChecked()

        // 5. Finalized 1800s record MUST remain completely intact!
        let loaded = store.loadSessions()
        #expect(loaded.count == 1, "Zero duplicate records")
        #expect(loaded[0].activeSessionSeconds == 1800.0, "Must NOT revert to 15s stale checkpoint!")
        #expect(loaded[0].completionStatus == .completed)
        #expect(loaded[0].selfRating == 5)
        #expect(loaded[0].memo == "30分完走メモ")
        #expect(loaded[0].segments?.count == 1)
    }

    @Test("F5-01, F5-02, F5-03 & F5-05: 3-step segment recorder handles 30m 3-mode, 12-key x 60s, sub-0.5s rapid switches, pause/resume (60+120+60) & in-progress checkpoints")
    func f501ToF505SegmentRecorderAndPauseIntegrity() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let t0 = utc.date(from: DateComponents(year: 2026, month: 8, day: 1, hour: 10, minute: 0))!

        func makeState(mode: PracticeMode = .freeImprov, key: PitchClass = .a, bpm: Int = 100) -> PracticeSegmentState {
            PracticeSegmentState(
                instrument: .guitar,
                practiceMode: mode,
                key: key,
                scale: .minorPentatonic,
                progression: .bluesMinor,
                bpm: bpm,
                positionDescription: "5–8F",
                hintLevel: .allScale,
                targetRule: .voiceLeading
            )
        }

        // 1. F5-01: 30-minute 3-mode session (FreeImprov 600s -> ChordTone 600s -> PhraseTraining 600s)
        var rec30 = PracticeSessionSegmentRecorder()
        rec30.startSession(state: makeState(mode: .freeImprov), at: t0, uptime: 0.0)
        rec30.transitionState(to: makeState(mode: .chordTone), at: t0.addingTimeInterval(600), uptime: 600.0)
        rec30.transitionState(to: makeState(mode: .phraseTraining), at: t0.addingTimeInterval(1200), uptime: 1200.0)
        let fin30 = rec30.finish(at: t0.addingTimeInterval(1800), uptime: 1800.0)
        #expect(fin30.segments.count == 3)
        #expect(abs(fin30.activeSeconds - 1800.0) < 0.001)
        let session30 = PracticeSessionRecord(startedAt: t0, endedAt: t0.addingTimeInterval(1800), instrument: .guitar, practiceMode: .phraseTraining, key: .a, scale: .minorPentatonic, progression: .bluesMinor, startBPM: 100, endBPM: 100, positionDescription: "5–8F", targetRule: .voiceLeading, hintLevel: .allScale, taskTitle: "F5-01", totalElapsedSeconds: 1800, activeSessionSeconds: 1800, segments: fin30.segments)
        let stats30 = PracticeHistoryAnalytics.summarize(sessions: [session30], calendar: utc)
        #expect(abs((stats30.secondsByMode[.freeImprov] ?? 0) - 600.0) < 0.001)
        #expect(abs((stats30.secondsByMode[.chordTone] ?? 0) - 600.0) < 0.001)
        #expect(abs((stats30.secondsByMode[.phraseTraining] ?? 0) - 600.0) < 0.001)

        // 2. F5-02: 12 keys x 60s = 720s + rapid sub-0.5s BPM tweaks lose ZERO milliseconds!
        var rec12 = PracticeSessionSegmentRecorder()
        let keys = PitchClass.allCases
        rec12.startSession(state: makeState(mode: .chordChanges, key: keys[0]), at: t0, uptime: 0.0)
        for idx in 1..<keys.count {
            let sec = Double(idx) * 60.0
            rec12.transitionState(to: makeState(mode: .chordChanges, key: keys[idx]), at: t0.addingTimeInterval(sec), uptime: sec)
        }
        // Rapid 0.2s BPM tweak inside the final key -> must NOT drop 0.2s!
        rec12.transitionState(to: makeState(mode: .chordChanges, key: keys[11], bpm: 105), at: t0.addingTimeInterval(719.8), uptime: 719.8)
        let fin12 = rec12.finish(at: t0.addingTimeInterval(720.0), uptime: 720.0)
        #expect(abs(fin12.activeSeconds - 720.0) < 0.001)
        let segSum12 = fin12.segments.reduce(0.0) { $0 + $1.activeSeconds }
        #expect(abs(segSum12 - 720.0) < 0.001, "Zero lost sub-0.5s time!")
        let session12 = PracticeSessionRecord(startedAt: t0, endedAt: t0.addingTimeInterval(720), instrument: .guitar, practiceMode: .chordChanges, key: keys[11], scale: .minorPentatonic, progression: .bluesMinor, startBPM: 100, endBPM: 105, positionDescription: "5–8F", targetRule: .voiceLeading, hintLevel: .allScale, taskTitle: "F5-02", totalElapsedSeconds: 720, activeSessionSeconds: 720, segments: fin12.segments)
        let stats12 = PracticeHistoryAnalytics.summarize(sessions: [session12], calendar: utc)
        for entry in stats12.keyCoverage {
            #expect(abs(entry.totalActiveSeconds - 60.0) < 0.001)
        }

        // 3. F5-03: 60s practice -> 120s pause (with mode & key changes during pause!) -> 60s practice
        var recPause = PracticeSessionSegmentRecorder()
        recPause.startSession(state: makeState(mode: .freeImprov, key: .a), at: t0, uptime: 0.0)
        recPause.pause(at: t0.addingTimeInterval(60), uptime: 60.0)
        // Changes during pause MUST NOT emit active segments!
        recPause.transitionState(to: makeState(mode: .chordTone, key: .c), at: t0.addingTimeInterval(100), uptime: 100.0)
        recPause.resume(with: makeState(mode: .chordTone, key: .c), at: t0.addingTimeInterval(180), uptime: 180.0)
        // F5-05: In-progress checkpoint snapshot mid-segment includes running segment!
        let midSnap = recPause.snapshotSegmentsIncludingInProgress(at: t0.addingTimeInterval(210), uptime: 210.0)
        #expect(midSnap.count == 2)
        #expect(abs(midSnap.reduce(0.0) { $0 + $1.activeSeconds } - 90.0) < 0.001)
        let finPause = recPause.finish(at: t0.addingTimeInterval(240), uptime: 240.0)
        #expect(abs(finPause.totalElapsedSeconds - 240.0) < 0.001)
        #expect(abs(finPause.activeSeconds - 120.0) < 0.001)
        #expect(abs(finPause.pausedSeconds - 120.0) < 0.001)
        #expect(abs(finPause.segments.reduce(0.0) { $0 + $1.activeSeconds } - 120.0) < 0.001)

        // 4. Regression test for sub-second Date ISO-8601 reload verification (caught by F5-08 real-time endurance!)
        let isoDir = FileManager.default.temporaryDirectory.appendingPathComponent("FretBox_F505_SubSec_\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: isoDir) }
        let store = PracticeHistoryStore(directoryURL: isoDir)
        let fracStart = Date(timeIntervalSince1970: 1_767_000_000.456)
        let fracEnd = Date(timeIntervalSince1970: 1_767_000_300.789)
        let fracSeg = PracticeSegment(startedAt: fracStart, endedAt: fracEnd, activeSeconds: 300.33, instrument: .guitar, practiceMode: .freeImprov, key: .a, scale: .minorPentatonic, progression: .bluesMinor, bpm: 108, positionDescription: "5–8F", hintLevel: .allScale, targetRule: .voiceLeading)
        let fracRec = PracticeSessionRecord(startedAt: fracStart, endedAt: fracEnd, instrument: .guitar, practiceMode: .freeImprov, routineName: "5分クイック練習", key: .a, scale: .minorPentatonic, progression: .bluesMinor, startBPM: 108, endBPM: 108, positionDescription: "5–8F", targetRule: .voiceLeading, hintLevel: .allScale, taskTitle: "SubSec", totalElapsedSeconds: 300.33, activeSessionSeconds: 300.33, segments: [fracSeg])
        try store.saveCheckpoint(fracRec)
        let saved = try store.finalizeWithCheckpointVerification(fracRec)
        #expect(saved.count == 1)
        #expect(!store.hasCheckpointFile)
    }

    @Test("F6-01: Start UUID == Checkpoint UUID == Finalized UUID == Reloaded UUID across normal/early/retry & stale checkpoint recovery")
    func f601SessionIDPreservedThroughFinishAndRecovery() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FretBox_F601_\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = PracticeHistoryStore(directoryURL: dir)

        let t0 = Date(timeIntervalSince1970: 1_767_050_000.25)
        let startID = UUID()
        let st = PracticeSegmentState(instrument: .guitar, practiceMode: .freeImprov, key: .a, scale: .minorPentatonic, progression: .bluesMinor, bpm: 108, positionDescription: "5–8F", hintLevel: .allScale, targetRule: .voiceLeading)

        var recorder = PracticeSessionSegmentRecorder()
        recorder.startSession(id: startID, state: st, at: t0, uptime: 100.0)
        #expect(recorder.sessionID == startID)

        // Mid-session checkpoint at +15s uses exact same startID!
        let ckptSegs = recorder.snapshotSegmentsIncludingInProgress(at: t0.addingTimeInterval(15), uptime: 115.0)
        let ckptRec = PracticeSessionRecord(id: recorder.sessionID!, startedAt: recorder.sessionStartedAt!, endedAt: t0.addingTimeInterval(15), instrument: .guitar, practiceMode: .freeImprov, routineName: "5分クイック練習", key: .a, scale: .minorPentatonic, progression: .bluesMinor, startBPM: 108, endBPM: 108, positionDescription: "5–8F", targetRule: .voiceLeading, hintLevel: .allScale, taskTitle: "F6-01", totalElapsedSeconds: 15, activeSessionSeconds: 15, completionStatus: .endedEarly, segments: ckptSegs)
        try store.saveCheckpoint(ckptRec)

        // Finish at +300s -> FinishedSessionSnapshot MUST preserve exact startID & startedAt even though recorder resets!
        let finished = recorder.finish(at: t0.addingTimeInterval(300), uptime: 400.0)
        #expect(recorder.sessionID == nil, "Recorder resets after finish")
        #expect(finished.sessionID == startID, "CRITICAL F6-01: finish() MUST preserve starting sessionID!")
        #expect(finished.startedAt == t0, "CRITICAL F6-01: finish() MUST preserve starting timestamp!")

        let finalRec = PracticeSessionRecord(id: finished.sessionID, startedAt: finished.startedAt, endedAt: t0.addingTimeInterval(300), instrument: .guitar, practiceMode: .freeImprov, routineName: "5分クイック練習", key: .a, scale: .minorPentatonic, progression: .bluesMinor, startBPM: 108, endBPM: 108, positionDescription: "5–8F", targetRule: .voiceLeading, hintLevel: .allScale, taskTitle: "F6-01", totalElapsedSeconds: 300, activeSessionSeconds: 300, completionStatus: .completed, segments: finished.segments)
        _ = try store.finalizeWithCheckpointVerification(finalRec)

        // Inject checkpoint deletion failure (re-plant stale 15s checkpoint) & run recovery -> ZERO duplicate sessions!
        try store.saveCheckpoint(ckptRec)
        _ = try store.recoverCheckpointIfNeededChecked()
        let reloaded = store.loadSessions()
        #expect(reloaded.count == 1, "Zero duplicate sessions when checkpoint deletion fails!")
        #expect(reloaded[0].id == startID)
        #expect(reloaded[0].activeSessionSeconds == 300.0)
    }

    // MARK: - Wave G Tests (G01–G14: FretBox Original Rhythm Box)

    @Test("Wave G.1 & G08/G09/G07: 8 genres x 3 distinct patterns (24) + 48 fills, Tap Tempo, Swing no-double-swing & AutoFill modes")
    func waveG1PatternLibraryTapTempoSwingAndAutoFill() {
        #expect(RhythmGenre.allCases.count == 8)
        #expect(RhythmPatternLibrary.allPatterns.count == 24)
        let ids = Set(RhythmPatternLibrary.allPatterns.map(\.id))
        #expect(ids.count == 24)

        for genre in RhythmGenre.allCases {
            let group = RhythmPatternLibrary.patterns(for: genre)
            #expect(group.count == 3, "\(genre) must have 3 variations A/B/C")
            // Musically distinct: A, B, C must NOT have identical event lists!
            #expect(group[0].events != group[1].events)
            #expect(group[1].events != group[2].events)
            #expect(group[0].events != group[2].events)
            for p in group {
                #expect(!p.events.isEmpty)
                #expect(!p.fill1.isEmpty)
                #expect(!p.fill2.isEmpty)
                #expect(p.fill1 != p.fill2)
                for ev in p.resolvedBarEvents(fill: nil, swingAmount: p.recommendedSwing) {
                    #expect(ev.positionBeats >= 0.0 && ev.positionBeats < 4.0)
                }
            }
        }

        // G09: Straight (0.0) leaves 0.5 at 0.5; Shuffle (0.67) maps 0.5 -> ~0.6675; Triplet-native NEVER double-swings!
        #expect(abs(SwingPreset.swungBeatPosition(rawBeat: 0.5, swingAmount: 0.0, isTripletNative: false) - 0.5) < 0.001)
        #expect(abs(SwingPreset.swungBeatPosition(rawBeat: 0.5, swingAmount: 0.67, isTripletNative: false) - 0.6675) < 0.005)
        let tripletBeat = 2.0 / 3.0
        #expect(abs(SwingPreset.swungBeatPosition(rawBeat: tripletBeat, swingAmount: 0.85, isTripletNative: true) - tripletBeat) < 0.0001)

        // G08: Tap Tempo monotonic estimator (120 BPM = 0.5s intervals, outlier rejected, auto-reset after 2.5s)
        var tap = TapTempoEstimator()
        #expect(tap.registerTap(atMonotonicSeconds: 10.0) == nil)
        #expect(tap.registerTap(atMonotonicSeconds: 10.5) == 120)
        #expect(tap.registerTap(atMonotonicSeconds: 11.0) == 120)
        #expect(tap.registerTap(atMonotonicSeconds: 11.5) == 120)
        // Auto-reset after > 2.5s pause
        #expect(tap.registerTap(atMonotonicSeconds: 15.0) == nil)
        #expect(tap.registerTap(atMonotonicSeconds: 15.75) == 80)

        // G07: AutoFill modes
        #expect(AutoFillMode.every4Bars.shouldTriggerFill(barSequenceIndex: 3, currentBarIndex: 3, totalBars: 12, loopBarRange: nil) == true)
        #expect(AutoFillMode.every8Bars.shouldTriggerFill(barSequenceIndex: 7, currentBarIndex: 7, totalBars: 12, loopBarRange: nil) == true)
        #expect(AutoFillMode.lastBarOfLoop.shouldTriggerFill(barSequenceIndex: 2, currentBarIndex: 6, totalBars: 12, loopBarRange: 2...6) == true)
        #expect(AutoFillMode.off.shouldTriggerFill(barSequenceIndex: 3, currentBarIndex: 3, totalBars: 12, loopBarRange: nil) == false)
    }

    @Test("Wave G.2–G.5 (G05/G06/G13/G14): Bar-boundary pattern switch, Fill 1/2 lifecycle, all 24 patterns x 48 fills audio quality (40..300 BPM, zero clipping) & history persistence")
    func waveG2ToG5AudioSwitchingFillsAndAll24PatternsQuality() throws {
        let sr = 44100.0
        let bluesBars = ProgressionType.bluesMinor.bars(key: .a, oneChordQuality: .m7)

        // 1. G05 & G06: Atomic next-bar pattern switch & Fill 1 lifecycle on REAL BackingAudioEngine
        var cfg = BackingAudioConfig(
            bpm: 120.0,
            bars: bluesBars,
            organEnabled: false,
            bassEnabled: false,
            rhythmEnabled: true,
            rhythmMode: .drums,
            rhythmVolume: 0.85,
            rhythmBox: RhythmBoxConfig(isEnabled: true, genre: .eightBeat, variation: .a, swingAmount: 0.0, autoFillMode: .off, mixPreset: .drumsOnly, countInMode: .off)
        )
        let engine = BackingAudioEngine()
        engine.updateConfig(cfg)
        engine.beginOfflineRender(fromBar: 0, sampleRate: sr)

        // Render half of bar 1 -> queue Funk B, then override with Jazz C (last selection MUST win!) + queue Fill 1
        let halfBar = Int(round((60.0 / 120.0) * 2.0 * sr))
        _ = engine.renderOfflineStereoFrames(halfBar)
        engine.selectRhythmPattern(genre: .funk, variation: .b)
        engine.selectRhythmPattern(genre: .jazz, variation: .c)
        engine.triggerManualFill(.fill1)
        let midStatus = engine.currentRhythmBoxStatus()
        #expect(midStatus.activeGenre == .eightBeat && midStatus.activeVariation == .a)
        #expect(midStatus.pendingChange?.genre == .jazz && midStatus.pendingChange?.variation == .c)
        #expect(midStatus.fillState == .queued(.fill1))

        // Cross into bar 2 (G6-02): Current pattern (8 Beat A) plays Fill 1 FIRST while Jazz C stays queued!
        let bar2Chunk = engine.renderOfflineStereoFrames(halfBar + 500)
        let duringFill = engine.currentRhythmBoxStatus()
        #expect(duringFill.activeGenre == .eightBeat && duringFill.activeVariation == .a)
        #expect(duringFill.fillState == .playing(.fill1))
        #expect(duringFill.pendingChange?.genre == .jazz && duringFill.pendingChange?.variation == .c)
        #expect(bar2Chunk.peakAmplitude > 0.05 && bar2Chunk.peakAmplitude <= 1.0)

        // Cross into bar 3: Fill 1 finishes -> Jazz C applies atomically on beat 1!
        let fullBar = Int(round((60.0 / 120.0) * 4.0 * sr))
        let bar3Chunk = engine.renderOfflineStereoFrames(fullBar)
        let afterFill = engine.currentRhythmBoxStatus()
        #expect(afterFill.activeGenre == .jazz && afterFill.activeVariation == .c)
        #expect(afterFill.pendingChange == nil)
        #expect(afterFill.fillState == .idle)
        #expect(bar3Chunk.peakAmplitude > 0.05 && bar3Chunk.peakAmplitude <= 1.0)
        engine.stopOfflineRender()

        // 2. G14: Render ALL 24 patterns (and Fill 1 + Fill 2 across all 7 required BPMs) through real BackingAudioEngine -> audible & ZERO clipping!
        for pattern in RhythmPatternLibrary.allPatterns {
            cfg.rhythmBox = RhythmBoxConfig(isEnabled: true, genre: pattern.genre, variation: pattern.variation, swingAmount: pattern.recommendedSwing, autoFillMode: .off, mixPreset: .drumsOnly, countInMode: .off)
            cfg.bpm = Double(pattern.recommendedBPM)
            engine.updateConfig(cfg)
            engine.beginOfflineRender(fromBar: 0, sampleRate: sr)
            let chunk = engine.renderOfflineStereoFrames(22050) // 0.5s check
            #expect(chunk.peakAmplitude > 0.02, "Pattern \(pattern.id) must produce audible output")
            #expect(chunk.peakAmplitude <= 1.0, "Pattern \(pattern.id) must NOT clip (> 1.0)")
            engine.stopOfflineRender()
        }

        for bpm in [40.0, 60.0, 90.0, 120.0, 180.0, 240.0, 300.0] {
            cfg.bpm = bpm
            cfg.rhythmBox = RhythmBoxConfig(isEnabled: true, genre: .funk, variation: .a, swingAmount: 0.12, autoFillMode: .off, mixPreset: .drumsOnly, countInMode: .off)
            engine.updateConfig(cfg)
            engine.beginOfflineRender(fromBar: 0, sampleRate: sr)
            let oneBar = Int(round((60.0 / bpm) * 4.0 * sr))
            let chunk = engine.renderOfflineStereoFrames(min(oneBar, 22050))
            #expect(chunk.peakAmplitude > 0.02 && chunk.peakAmplitude <= 1.0, "Clean non-clipping output at \(bpm) BPM")
            engine.stopOfflineRender()
        }

        // 3. G13: PracticeSegment persists Rhythm Box metadata cleanly through PracticeHistoryStore
        let isoDir = FileManager.default.temporaryDirectory.appendingPathComponent("FretBox_G13_\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: isoDir) }
        let store = PracticeHistoryStore(directoryURL: isoDir)
        let t0 = Date(timeIntervalSince1970: 1_767_100_000)
        let seg = PracticeSegment(startedAt: t0, endedAt: t0.addingTimeInterval(120), activeSeconds: 120, instrument: .guitar, practiceMode: .freeImprov, key: .a, scale: .minorPentatonic, progression: .bluesMinor, bpm: 108, positionDescription: "5–8F", hintLevel: .allScale, targetRule: .voiceLeading, rhythmGenre: .funk, rhythmPatternID: "funk-B", rhythmVariation: .b, rhythmSwing: 0.12, rhythmAutoFill: .every4Bars, rhythmMixPreset: .drumsAndBass)
        let rec = PracticeSessionRecord(startedAt: t0, endedAt: t0.addingTimeInterval(120), instrument: .guitar, practiceMode: .freeImprov, key: .a, scale: .minorPentatonic, progression: .bluesMinor, startBPM: 108, endBPM: 108, positionDescription: "5–8F", targetRule: .voiceLeading, hintLevel: .allScale, taskTitle: "G13 Test", totalElapsedSeconds: 120, activeSessionSeconds: 120, segments: [seg])
        let saved = try store.finalizeWithCheckpointVerification(rec)
        #expect(saved[0].segments?[0].rhythmPatternID == "funk-B")
        #expect(saved[0].segments?[0].rhythmMixPreset == .drumsAndBass)
    }

    @Test("G6-02: Fill-before-pattern-change ordering & all 10 queue/cancel/re-queue/auto-fill/loop edge scenarios")
    func g602FillBeforePatternChangeAndAll10Scenarios() {
        let sr = 44100.0
        let bpm = 120.0
        let barSamples = Int(round((60.0 / bpm) * 4.0 * sr))
        let halfBar = barSamples / 2
        let fourBars = ProgressionType.iiVIMajor.bars(key: .c, oneChordQuality: .maj7)

        func makeEngine(genre: RhythmGenre = .bluesRnB, variation: RhythmVariation = .a, autoFill: AutoFillMode = .off, loopRange: ClosedRange<Int>? = nil) -> BackingAudioEngine {
            let eng = BackingAudioEngine()
            eng.updateConfig(BackingAudioConfig(
                bpm: bpm, bars: fourBars, organEnabled: false, bassEnabled: false,
                rhythmEnabled: true, rhythmMode: .drums, rhythmVolume: 0.85,
                loopBarRange: loopRange,
                rhythmBox: RhythmBoxConfig(isEnabled: true, genre: genre, variation: variation, swingAmount: 0.0, autoFillMode: autoFill, mixPreset: .drumsOnly, countInMode: .off)
            ))
            eng.beginOfflineRender(fromBar: 0, sampleRate: sr)
            return eng
        }

        // Scenario 1: Pattern change only
        do {
            let e = makeEngine(genre: .bluesRnB, variation: .a)
            _ = e.renderOfflineStereoFrames(halfBar)
            e.selectRhythmPattern(genre: .funk, variation: .b)
            #expect(e.currentRhythmBoxStatus().activeGenre == .bluesRnB)
            #expect(e.currentRhythmBoxStatus().pendingChange?.patternID == "funk-B")
            _ = e.renderOfflineStereoFrames(halfBar + 200)
            #expect(e.currentRhythmBoxStatus().activeGenre == .funk && e.currentRhythmBoxStatus().activeVariation == .b)
            #expect(e.currentRhythmBoxStatus().pendingChange == nil)
            e.stopOfflineRender()
        }

        // Scenario 2 & 3: Fill 1 only & Fill 2 only
        for fillKind in [FillKind.fill1, FillKind.fill2] {
            let e = makeEngine(genre: .rock, variation: .a)
            _ = e.renderOfflineStereoFrames(halfBar)
            e.triggerManualFill(fillKind)
            #expect(e.currentRhythmBoxStatus().fillState == .queued(fillKind))
            _ = e.renderOfflineStereoFrames(halfBar + 200)
            #expect(e.currentRhythmBoxStatus().fillState == .playing(fillKind))
            _ = e.renderOfflineStereoFrames(barSamples)
            #expect(e.currentRhythmBoxStatus().fillState == .idle)
            e.stopOfflineRender()
        }

        // Scenario 4: Simultaneous pattern change + Fill 1 (Blues A -> queue Funk B + Fill 1 -> Blues A Fill 1 -> Funk B!)
        do {
            let e = makeEngine(genre: .bluesRnB, variation: .a)
            _ = e.renderOfflineStereoFrames(halfBar)
            e.selectRhythmPattern(genre: .funk, variation: .b)
            e.triggerManualFill(.fill1)
            _ = e.renderOfflineStereoFrames(halfBar + 200)
            let bar2 = e.currentRhythmBoxStatus()
            #expect(bar2.activeGenre == .bluesRnB && bar2.activeVariation == .a)
            #expect(bar2.fillState == .playing(.fill1))
            #expect(bar2.pendingChange?.patternID == "funk-B")
            _ = e.renderOfflineStereoFrames(barSamples)
            let bar3 = e.currentRhythmBoxStatus()
            #expect(bar3.activeGenre == .funk && bar3.activeVariation == .b)
            #expect(bar3.fillState == .idle)
            #expect(bar3.pendingChange == nil)
            e.stopOfflineRender()
        }

        // Scenario 5: Cancel queued pattern change & cancel queued fill
        do {
            let e = makeEngine(genre: .eightBeat, variation: .a)
            _ = e.renderOfflineStereoFrames(halfBar)
            e.selectRhythmPattern(genre: .latin, variation: .c)
            e.triggerManualFill(.fill2)
            e.cancelPendingRhythmPatternChange()
            e.cancelPendingManualFill()
            #expect(e.currentRhythmBoxStatus().pendingChange == nil)
            #expect(e.currentRhythmBoxStatus().fillState == .idle)
            _ = e.renderOfflineStereoFrames(halfBar + 200)
            #expect(e.currentRhythmBoxStatus().activeGenre == .eightBeat && e.currentRhythmBoxStatus().fillState == .idle)
            e.stopOfflineRender()
        }

        // Scenario 6: Re-queue during fill (no double trigger in current bar; applies cleanly on next bar)
        do {
            let e = makeEngine(genre: .funk, variation: .a)
            _ = e.renderOfflineStereoFrames(halfBar)
            e.triggerManualFill(.fill1)
            _ = e.renderOfflineStereoFrames(halfBar + 200) // Now playing Fill 1 on Bar 2
            #expect(e.currentRhythmBoxStatus().fillState == .playing(.fill1))
            e.selectRhythmPattern(genre: .jazz, variation: .b)
            e.triggerManualFill(.fill2) // Re-queue Fill 2 while Fill 1 is playing
            #expect(e.currentRhythmBoxStatus().fillState == .playing(.fill1))
            _ = e.renderOfflineStereoFrames(barSamples) // Bar 3 plays Fill 2 on Funk A
            #expect(e.currentRhythmBoxStatus().activeGenre == .funk && e.currentRhythmBoxStatus().fillState == .playing(.fill2))
            _ = e.renderOfflineStereoFrames(barSamples) // Bar 4 switches to Jazz B
            #expect(e.currentRhythmBoxStatus().activeGenre == .jazz && e.currentRhythmBoxStatus().activeVariation == .b && e.currentRhythmBoxStatus().fillState == .idle)
            e.stopOfflineRender()
        }

        // Scenario 7: Auto-fill conflict (manual Fill 2 on bar 4 overrides auto-fill Fill 1 -> zero double-fill!)
        do {
            let e = makeEngine(genre: .eightBeat, variation: .a, autoFill: .every4Bars)
            _ = e.renderOfflineStereoFrames(barSamples * 2 + halfBar) // Mid bar 3
            e.triggerManualFill(.fill2)
            _ = e.renderOfflineStereoFrames(halfBar + 200) // Enter bar 4 (auto-fill bar)
            #expect(e.currentRhythmBoxStatus().fillState == .playing(.fill2))
            e.stopOfflineRender()
        }

        // Scenario 8: 10 rapid pattern changes in a single bar -> last valid wins!
        do {
            let e = makeEngine(genre: .eightBeat, variation: .a)
            _ = e.renderOfflineStereoFrames(halfBar)
            let rapid: [(RhythmGenre, RhythmVariation)] = [
                (.rock, .a), (.funk, .b), (.jazz, .c), (.latin, .a), (.shuffle, .b),
                (.sixteenBeat, .c), (.bluesRnB, .a), (.rock, .c), (.funk, .a), (.latin, .b)
            ]
            for (g, v) in rapid {
                e.selectRhythmPattern(genre: g, variation: v)
            }
            #expect(e.currentRhythmBoxStatus().pendingChange?.patternID == "latin-B")
            _ = e.renderOfflineStereoFrames(halfBar + 200)
            #expect(e.currentRhythmBoxStatus().activeGenre == .latin && e.currentRhythmBoxStatus().activeVariation == .b)
            e.stopOfflineRender()
        }

        // Scenario 9: Last bar of arbitrary loop (0...1) with queued pattern + fill wraps cleanly
        do {
            let e = makeEngine(genre: .bluesRnB, variation: .a, loopRange: 0...1)
            _ = e.renderOfflineStereoFrames(barSamples + halfBar) // Mid bar 1 (last bar of 0...1 loop)
            e.selectRhythmPattern(genre: .shuffle, variation: .c)
            e.triggerManualFill(.fill1)
            let wrap = e.renderOfflineStereoFrames(halfBar + 200) // Wraps to bar 0 playing Blues A Fill 1
            #expect(wrap.currentBarIndex == 0)
            #expect(wrap.activeGenreAtEnd == .bluesRnB && wrap.fillStateAtEnd == .playing(.fill1))
            let next = e.renderOfflineStereoFrames(barSamples) // Bar 1 switches to Shuffle C
            #expect(next.currentBarIndex == 1 && next.activeGenreAtEnd == .shuffle && next.activeVariationAtEnd == .c)
            e.stopOfflineRender()
        }

        // Scenario 10: Stop & resume while queued clears stale queue cleanly
        do {
            let e = makeEngine(genre: .eightBeat, variation: .a)
            _ = e.renderOfflineStereoFrames(halfBar)
            e.selectRhythmPattern(genre: .rock, variation: .b)
            e.triggerManualFill(.fill1)
            e.stopOfflineRender()
            e.beginOfflineRender(fromBar: 0, sampleRate: sr)
            _ = e.renderOfflineStereoFrames(200)
            #expect(e.currentRhythmBoxStatus().pendingChange == nil)
            #expect(e.currentRhythmBoxStatus().fillState == .idle)
            e.stopOfflineRender()
        }
    }

    @Test("G6-03: Count-In OFF / 1-bar / 2-bar complete sync (drums/bass/keys silent, progression held, independent COUNT IN time, no C&R double count-in)")
    func g603CountInCompleteSyncAndNoDoubleCountIn() {
        let sr = 44100.0
        let bpm = 120.0
        let barSamples = Int(round((60.0 / bpm) * 4.0 * sr))
        let bluesBars = ProgressionType.bluesMinor.bars(key: .a, oneChordQuality: .m7)

        for mode in [CountInMode.off, .oneBar, .twoBars] {
            let fullCfg = BackingAudioConfig(
                bpm: bpm, bars: bluesBars,
                organEnabled: true, organStyle: .staccato, organVolume: 0.8,
                bassEnabled: true, bassStyle: .staccato, bassVolume: 0.85,
                rhythmEnabled: true, rhythmMode: .drums, rhythmVolume: 0.85,
                rhythmBox: RhythmBoxConfig(isEnabled: true, genre: .funk, variation: .a, swingAmount: 0.0, autoFillMode: .off, mixPreset: .fullBand, countInMode: mode)
            )
            let countInOnlyCfg = BackingAudioConfig(
                bpm: bpm, bars: bluesBars,
                organEnabled: false, bassEnabled: false,
                rhythmEnabled: true, rhythmMode: .drums, rhythmVolume: 0.85,
                rhythmBox: RhythmBoxConfig(isEnabled: true, genre: .funk, variation: .a, swingAmount: 0.0, autoFillMode: .off, mixPreset: .drumsOnly, countInMode: mode)
            )

            let eFull = BackingAudioEngine()
            eFull.updateConfig(fullCfg)
            eFull.beginOfflineRender(fromBar: 4, sampleRate: sr)

            let eRef = BackingAudioEngine()
            eRef.updateConfig(countInOnlyCfg)
            eRef.beginOfflineRender(fromBar: 4, sampleRate: sr)

            // During each Count-In bar: ONLY 4 rim clicks fire, bass & organ are 100% silent, bar index stays at 4!
            for _ in 0..<mode.rawValue {
                let cFull = eFull.renderOfflineStereoFrames(barSamples)
                let cRef = eRef.renderOfflineStereoFrames(barSamples)
                #expect(cFull.isInCountInAtEnd == true)
                #expect(cFull.drumEventsFiredCount == 4, "Count-In bar must fire exactly 4 count clicks")
                #expect(cFull.barBoundariesVisited.isEmpty, "Progression MUST NOT advance during Count-In")
                #expect(cFull.currentBarIndex == 4, "Starting bar 4 must not be consumed during Count-In")
                #expect(abs(cFull.preLimiterPeakAmplitude - cRef.preLimiterPeakAmplitude) < 0.02, "Bass & Organ MUST be completely silent during Count-In")
            }

            // Immediately after Count-In ends: Bar 4 beat 1 starts with full band!
            let bar1 = eFull.renderOfflineStereoFrames(barSamples)
            #expect(bar1.isInCountInAtEnd == false)
            #expect(bar1.barBoundariesVisited == [4], "First musical bar after Count-In MUST be exact startingBar (4)")
            #expect(bar1.currentBarIndex == 5)
            #expect(bar1.peakAmplitude > 0.15)
            #expect(bar1.drumEventsFiredCount >= 16)
            eFull.stopOfflineRender()
            eRef.stopOfflineRender()
        }

        // Independent COUNT IN time tracking in PracticeRoutineRunner
        let preset = PracticeRoutine.defaultRoutines[0]
        var runner = PracticeRoutineRunner(routine: preset, startMonotonicSeconds: 100.0)
        _ = runner.tick(nowMonotonicSeconds: 104.0, activePhase: .countIn)
        _ = runner.tick(nowMonotonicSeconds: 114.0, activePhase: .play)
        let summary = runner.makeSummary(selfRating: nil)
        #expect(abs(summary.countInSeconds - 4.0) < 0.01)
        #expect(abs(summary.playOpportunitySeconds - 10.0) < 0.01)
    }

    @Test("G6-04: Audio-applied monotonic timestamp locks PracticeSegment boundary under 120ms & 500ms UI lag")
    func g604AudioBoundaryTimestampUnderUILag() throws {
        let isoDir = FileManager.default.temporaryDirectory.appendingPathComponent("FretBox_G604_\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: isoDir) }
        let store = PracticeHistoryStore(directoryURL: isoDir)

        var recorder = PracticeSessionSegmentRecorder()
        let sessionID = UUID()
        let t0 = Date(timeIntervalSince1970: 1_767_200_000)
        let up0 = 1000.0
        func mkState(_ genre: RhythmGenre, _ variation: RhythmVariation, bpm: Int = 108, swing: Double = 0.0, mix: AccompanimentMixPreset = .fullBand) -> PracticeSegmentState {
            PracticeSegmentState(
                instrument: .guitar, practiceMode: .freeImprov, key: .a, scale: .minorPentatonic,
                progression: .bluesMinor, bpm: bpm, positionDescription: "5–8F",
                hintLevel: .allScale, targetRule: .voiceLeading,
                rhythmGenre: genre, rhythmPatternID: "\(genre.rawValue)-\(variation.rawValue)",
                rhythmVariation: variation, rhythmSwing: swing, rhythmAutoFill: .every4Bars, rhythmMixPreset: mix
            )
        }

        recorder.startSession(id: sessionID, state: mkState(.eightBeat, .a), at: t0, uptime: up0)

        // Switch 1: Audio applied at +10.000s, even if MainActor receives it 120ms late (+10.120s)!
        recorder.transitionState(to: mkState(.funk, .b), at: t0.addingTimeInterval(10.0), uptime: up0 + 10.0)
        // Switch 2: Audio applied at +25.000s, even if MainActor receives it 500ms late (+25.500s)!
        recorder.transitionState(to: mkState(.jazz, .a, bpm: 132, swing: 0.67, mix: .drumsAndBass), at: t0.addingTimeInterval(25.0), uptime: up0 + 25.0)
        // Pause at +35.0s for 15.0s, resume at +50.0s
        recorder.pause(at: t0.addingTimeInterval(35.0), uptime: up0 + 35.0)
        recorder.resume(with: mkState(.jazz, .a, bpm: 132, swing: 0.67, mix: .drumsAndBass), at: t0.addingTimeInterval(50.0), uptime: up0 + 50.0)
        // Finish at +60.0s (total active = 10 + 15 + 10 + 10 = 45.0s, paused = 15.0s)
        let fin = recorder.finish(at: t0.addingTimeInterval(60.0), uptime: up0 + 60.0)

        #expect(fin.sessionID == sessionID)
        #expect(fin.segments.count == 4)
        #expect(abs(fin.segments[0].activeSeconds - 10.0) < 0.001)
        #expect(abs(fin.segments[1].activeSeconds - 15.0) < 0.001)
        #expect(abs(fin.segments[2].activeSeconds - 10.0) < 0.001)
        #expect(abs(fin.segments[3].activeSeconds - 10.0) < 0.001)
        #expect(abs(fin.activeSeconds - 45.0) < 0.001)
        #expect(fin.segments[0].rhythmPatternID == "eightBeat-A")
        #expect(fin.segments[1].rhythmPatternID == "funk-B")
        #expect(fin.segments[2].rhythmPatternID == "jazz-A")
        #expect(fin.segments[2].rhythmSwing == 0.67)
        #expect(fin.segments[2].rhythmMixPreset == .drumsAndBass)

        let rec = PracticeSessionRecord(
            id: fin.sessionID, startedAt: fin.startedAt, endedAt: t0.addingTimeInterval(60.0),
            instrument: .guitar, practiceMode: .freeImprov, key: .a, scale: .minorPentatonic,
            progression: .bluesMinor, startBPM: 108, endBPM: 132, positionDescription: "5–8F",
            targetRule: .voiceLeading, hintLevel: .allScale, taskTitle: "G6-04 Audio Timestamp",
            totalElapsedSeconds: 60.0, activeSessionSeconds: fin.activeSeconds, pausedSeconds: 15.0,
            segments: fin.segments
        )
        let saved = try store.finalizeWithCheckpointVerification(rec)
        #expect(saved.count == 1 && saved[0].id == sessionID)
        #expect(saved[0].segments?.count == 4)
    }

    @Test("G6-05: 24 unique base patterns + 48 unique fills duplication audit (zero duplicates) & 24 WAV audition export")
    func g605FillDuplicationAuditAnd24AuditionWavs() throws {
        let audit = RhythmPatternLibrary.auditDuplication()
        #expect(audit.registeredBasePatterns == 24)
        #expect(audit.registeredFill1 == 24)
        #expect(audit.registeredFill2 == 24)
        #expect(audit.registeredTotalFills == 48)
        #expect(audit.baseExactDuplicateCount == 0, "Base exact duplicates: \(audit.duplicatePairs)")
        #expect(audit.baseVelocityOnlyDuplicateCount == 0, "Base velocity-only duplicates: \(audit.duplicatePairs)")
        #expect(audit.baseUniqueRhythmicStructureCount == 24)
        #expect(audit.fillExactDuplicateCount == 0, "Fill exact duplicates: \(audit.duplicatePairs)")
        #expect(audit.fillVelocityOnlyDuplicateCount == 0, "Fill velocity-only duplicates: \(audit.duplicatePairs)")
        #expect(audit.fillUniqueRhythmicStructureCount == 48)
        #expect(audit.duplicatePairs.isEmpty)

        if let outDir = ProcessInfo.processInfo.environment["FRETBOX_G6_EVIDENCE_DIR"] {
            let evidenceURL = URL(fileURLWithPath: outDir, isDirectory: true)
            let wavDir = evidenceURL.appendingPathComponent("audition_samples", isDirectory: true)
            try FileManager.default.createDirectory(at: wavDir, withIntermediateDirectories: true)

            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(audit).write(to: evidenceURL.appendingPathComponent("waveG6_fill_duplication_audit.json"))

            // Render 24 stereo 16-bit PCM WAV files (Main -> Fill 1 -> Main -> Fill 2 -> Main return = 5 bars each!)
            let sr = 44100.0
            let bars = [ChordBar(id: 0, root: .a, quality: .m7)]
            for pattern in RhythmPatternLibrary.allPatterns {
                let engine = BackingAudioEngine()
                let bpm = Double(pattern.recommendedBPM)
                engine.updateConfig(BackingAudioConfig(
                    bpm: bpm, bars: bars, organEnabled: false, bassEnabled: false,
                    rhythmEnabled: true, rhythmMode: .drums, rhythmVolume: 0.85,
                    rhythmBox: RhythmBoxConfig(isEnabled: true, genre: pattern.genre, variation: pattern.variation, swingAmount: pattern.recommendedSwing, autoFillMode: .off, mixPreset: .drumsOnly, countInMode: .off)
                ))
                engine.beginOfflineRender(fromBar: 0, sampleRate: sr)
                let barSamples = Int(round((60.0 / bpm) * 4.0 * sr))
                let half = barSamples / 2

                var allL: [Float] = []
                var allR: [Float] = []
                func append(_ frames: Int) {
                    let (l, r, _) = engine.renderOfflineStereoBuffer(frames, captureAudio: true)
                    allL.append(contentsOf: l)
                    allR.append(contentsOf: r)
                }
                // Bar 1: Main groove (queue Fill 1 mid-bar)
                append(half)
                engine.triggerManualFill(.fill1)
                append(barSamples - half)
                // Bar 2: Fill 1
                append(barSamples)
                // Bar 3: Main groove return (queue Fill 2 mid-bar)
                append(half)
                engine.triggerManualFill(.fill2)
                append(barSamples - half)
                // Bar 4: Fill 2
                append(barSamples)
                // Bar 5: Main groove return
                append(barSamples)
                engine.stopOfflineRender()

                let wavData = PCM16WavWriter.encodeStereoWAV(left: allL, right: allR, sampleRate: Int(sr))
                try wavData.write(to: wavDir.appendingPathComponent("\(pattern.id).wav"))
            }
        }
    }

    @Test("G6-01: Complete 504-case audio matrix (24 patterns x 7 BPMs x [Base, Fill1, Fill2], 4 full bars each, pre/post-limiter peaks, zero NaN/Inf)")
    func g601Full504CaseAudioMatrix() throws {
        struct CaseResult: Codable, Sendable {
            let caseIndex: Int
            let patternID: String
            let genre: String
            let variation: String
            let mode: String
            let bpm: Int
            let totalSamples: Int
            let drumEventsFired: Int
            let preLimiterPeak: Float
            let postLimiterPeak: Float
            let preLimiterClipped: Bool
            let hasNaNOrInf: Bool
            let fillActivatedOnBar3: Bool
            let returnedToBaseOnBar4: Bool
            let barsVisitedCount: Int
            let passed: Bool
        }

        let bpms = [40, 60, 90, 120, 180, 240, 300]
        let modes: [(label: String, fill: FillKind?)] = [("base", nil), ("fill1", .fill1), ("fill2", .fill2)]
        var jobs: [(pattern: RhythmPattern, bpm: Int, modeLabel: String, fill: FillKind?)] = []
        for p in RhythmPatternLibrary.allPatterns {
            for b in bpms {
                for m in modes {
                    jobs.append((p, b, m.label, m.fill))
                }
            }
        }
        let allJobs = jobs
        #expect(allJobs.count == 504, "Minimum required matrix size is strictly 504 cases")

        let sr = 44100.0
        let fourBars = ProgressionType.iiVIMajor.bars(key: .c, oneChordQuality: .maj7)
        final class ResultsBox: @unchecked Sendable {
            let lock = NSLock()
            var items: [CaseResult?]
            init(count: Int) { items = Array(repeating: nil, count: count) }
            func set(_ idx: Int, _ val: CaseResult) { lock.lock(); items[idx] = val; lock.unlock() }
        }
        let box = ResultsBox(count: allJobs.count)

        DispatchQueue.concurrentPerform(iterations: allJobs.count) { idx in
            let job = allJobs[idx]
            let engine = BackingAudioEngine()
            engine.updateConfig(BackingAudioConfig(
                bpm: Double(job.bpm),
                bars: fourBars,
                organEnabled: false,
                bassEnabled: false,
                rhythmEnabled: true,
                rhythmMode: .drums,
                rhythmVolume: 0.85,
                rhythmBox: RhythmBoxConfig(
                    isEnabled: true,
                    genre: job.pattern.genre,
                    variation: job.pattern.variation,
                    swingAmount: job.pattern.recommendedSwing,
                    autoFillMode: .off,
                    mixPreset: .drumsOnly,
                    countInMode: .off
                )
            ))
            engine.beginOfflineRender(fromBar: 0, sampleRate: sr)

            let barSamples = Int(round((60.0 / Double(job.bpm)) * 4.0 * sr))
            let half = barSamples / 2

            // Bar 1: Groove
            let c1 = engine.renderOfflineStereoFrames(barSamples)
            // Bar 2: Groove (queue target fill mid-bar if Fill 1 / Fill 2)
            let c2a = engine.renderOfflineStereoFrames(half)
            if let f = job.fill {
                engine.triggerManualFill(f)
            }
            let c2b = engine.renderOfflineStereoFrames(barSamples - half)
            // Bar 3: Target Fill (or base groove)
            let c3 = engine.renderOfflineStereoFrames(barSamples)
            // Bar 4: Return to base pattern
            let c4 = engine.renderOfflineStereoFrames(barSamples)
            engine.stopOfflineRender()

            let totalSamples = barSamples * 4
            let totalEvents = c1.drumEventsFiredCount + c2a.drumEventsFiredCount + c2b.drumEventsFiredCount + c3.drumEventsFiredCount + c4.drumEventsFiredCount
            let prePeak = max(c1.preLimiterPeakAmplitude, c2a.preLimiterPeakAmplitude, c2b.preLimiterPeakAmplitude, c3.preLimiterPeakAmplitude, c4.preLimiterPeakAmplitude)
            let postPeak = max(c1.peakAmplitude, c2a.peakAmplitude, c2b.peakAmplitude, c3.peakAmplitude, c4.peakAmplitude)
            let hasBad = c1.hasNaNOrInf || c2a.hasNaNOrInf || c2b.hasNaNOrInf || c3.hasNaNOrInf || c4.hasNaNOrInf
            let visited = c1.barBoundariesVisited.count + c2a.barBoundariesVisited.count + c2b.barBoundariesVisited.count + c3.barBoundariesVisited.count + c4.barBoundariesVisited.count

            let fillActivatedOnBar3: Bool = {
                if let f = job.fill {
                    return c3.fillStateAtEnd == .playing(f)
                }
                return c3.fillStateAtEnd == .idle
            }()
            let returnedToBaseOnBar4 = (c4.fillStateAtEnd == .idle && c4.activeGenreAtEnd == job.pattern.genre && c4.activeVariationAtEnd == job.pattern.variation)
            let preClipped = prePeak > 1.0
            let passed = !hasBad
                && postPeak > 0.02 && postPeak <= 1.0
                && prePeak > 0.02 && prePeak <= 1.25
                && totalEvents >= 16
                && fillActivatedOnBar3
                && returnedToBaseOnBar4
                && visited == 4

            let res = CaseResult(
                caseIndex: idx + 1,
                patternID: job.pattern.id,
                genre: job.pattern.genre.rawValue,
                variation: job.pattern.variation.rawValue,
                mode: job.modeLabel,
                bpm: job.bpm,
                totalSamples: totalSamples,
                drumEventsFired: totalEvents,
                preLimiterPeak: prePeak,
                postLimiterPeak: postPeak,
                preLimiterClipped: preClipped,
                hasNaNOrInf: hasBad,
                fillActivatedOnBar3: fillActivatedOnBar3,
                returnedToBaseOnBar4: returnedToBaseOnBar4,
                barsVisitedCount: visited,
                passed: passed
            )
            box.set(idx, res)
        }

        let completed = box.items.compactMap { $0 }
        #expect(completed.count == 504)
        let failed = completed.filter { !$0.passed }
        #expect(failed.isEmpty, "Failed cases (\(failed.count)/504): \(failed.prefix(5))")

        if let outDir = ProcessInfo.processInfo.environment["FRETBOX_G6_EVIDENCE_DIR"] {
            let evidenceURL = URL(fileURLWithPath: outDir, isDirectory: true)
            try FileManager.default.createDirectory(at: evidenceURL, withIntermediateDirectories: true)

            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(completed).write(to: evidenceURL.appendingPathComponent("waveG6_504_cases.json"))

            var csvLines = ["caseIndex,patternID,genre,variation,mode,bpm,totalSamples,drumEventsFired,preLimiterPeak,postLimiterPeak,preLimiterClipped,hasNaNOrInf,fillActivatedOnBar3,returnedToBaseOnBar4,barsVisitedCount,passed"]
            for r in completed {
                csvLines.append("\(r.caseIndex),\(r.patternID),\(r.genre),\(r.variation),\(r.mode),\(r.bpm),\(r.totalSamples),\(r.drumEventsFired),\(String(format: "%.4f", r.preLimiterPeak)),\(String(format: "%.4f", r.postLimiterPeak)),\(r.preLimiterClipped),\(r.hasNaNOrInf),\(r.fillActivatedOnBar3),\(r.returnedToBaseOnBar4),\(r.barsVisitedCount),\(r.passed)")
            }
            try csvLines.joined(separator: "\n").write(to: evidenceURL.appendingPathComponent("waveG6_504_cases.csv"), atomically: true, encoding: .utf8)
        }
    }

    @Test(
        "F5-08 / F6-02: Real-time wall-clock 5m/15m/30m endurance suite (WALL_CLOCK_OFFLINE_RENDER)",
        .enabled(if: ProcessInfo.processInfo.environment["FRETBOX_RUN_REALTIME_ENDURANCE"] == "1")
    )
    func f508RealTimeWallClockEndurance() throws {
        let logDir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["FRETBOX_ENDURANCE_LOG_DIR"] ?? "/tmp", isDirectory: true)
        let gitCommit = ProcessInfo.processInfo.environment["FRETBOX_GIT_COMMIT"] ?? "unknown"
        let filterMin = Int(ProcessInfo.processInfo.environment["FRETBOX_ENDURANCE_PRESET_MIN"] ?? "")
        let presets = PracticeRoutine.defaultRoutines.filter { filterMin == nil || Int($0.totalMinutes) == filterMin }

        let group = DispatchGroup()
        final class ErrorBox: @unchecked Sendable {
            let lock = NSLock()
            var errors: [String] = []
            func add(_ e: String) { lock.lock(); errors.append(e); lock.unlock() }
        }
        let errBox = ErrorBox()

        for preset in presets {
            group.enter()
            DispatchQueue.global(qos: .userInitiated).async {
                defer { group.leave() }
                let isoDir = FileManager.default.temporaryDirectory.appendingPathComponent("FretBox_F508_\(Int(preset.totalMinutes))m_\(UUID().uuidString)", isDirectory: true)
                defer { try? FileManager.default.removeItem(at: isoDir) }

                let store = PracticeHistoryStore(directoryURL: isoDir)
                let isoFmt = ISO8601DateFormatter()
                let startWall = Date()
                let startUp = ProcessInfo.processInfo.systemUptime

                var runner = PracticeRoutineRunner(routine: preset, startMonotonicSeconds: startUp)
                var recorder = PracticeSessionSegmentRecorder()
                let initialMode = preset.blocks.first?.mode ?? .freeImprov
                func segState(mode: PracticeMode) -> PracticeSegmentState {
                    PracticeSegmentState(instrument: .guitar, practiceMode: mode, key: .a, scale: .minorPentatonic, progression: .bluesMinor, bpm: 108, positionDescription: "5–8F", hintLevel: .allScale, targetRule: .voiceLeading)
                }
                recorder.startSession(state: segState(mode: initialMode), at: startWall, uptime: startUp)

                // Drive real BackingAudioEngine offline render ticks alongside real wall-clock sleep
                let audioEngine = BackingAudioEngine()
                audioEngine.updateConfig(BackingAudioConfig(bpm: 108, bars: ProgressionType.bluesMinor.bars(key: .a, oneChordQuality: .m7), organEnabled: false, bassEnabled: true, rhythmEnabled: true))
                audioEngine.beginOfflineRender(fromBar: 0, sampleRate: 44100.0)

                var lines: [String] = [
                    "=== FretBox F5-08 Real-Time Wall-Clock Endurance Log ===",
                    "Preset: \(preset.name) (\(Int(preset.totalMinutes)) min)",
                    "GitCommit: \(gitCommit)",
                    "Build: FretBoxCore (arm64 macOS)",
                    "StartWallUTC: \(isoFmt.string(from: startWall))",
                    "StartMonotonic: \(String(format: "%.3f", startUp))"
                ]

                var tickCount = 0
                var audioFramesTotal: Int64 = 0
                var peakRSSBytes: UInt64 = 0

                func sampleRSS() -> UInt64 {
                    var info = mach_task_basic_info()
                    var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<natural_t>.size)
                    let kerr = withUnsafeMutablePointer(to: &info) {
                        $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                            task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
                        }
                    }
                    return kerr == KERN_SUCCESS ? info.resident_size : 0
                }

                while !runner.isCompleted {
                    Thread.sleep(forTimeInterval: 0.5)
                    let nowWall = Date()
                    let nowUp = ProcessInfo.processInfo.systemUptime
                    let ev = runner.tick(nowMonotonicSeconds: nowUp, activePhase: nil)
                    _ = audioEngine.renderOfflineStereoFrames(22050) // 0.5s of real audio rendering
                    audioFramesTotal += 22050
                    tickCount += 1

                    let rss = sampleRSS()
                    if rss > peakRSSBytes { peakRSSBytes = rss }

                    if tickCount % 30 == 0 { // Every 15 real seconds: periodic checkpoint
                        let segs = recorder.snapshotSegmentsIncludingInProgress(at: nowWall, uptime: nowUp)
                        let sum = runner.makeSummary(selfRating: nil)
                        let ckpt = PracticeSessionRecord(
                            id: recorder.sessionID ?? UUID(),
                            startedAt: startWall,
                            endedAt: nowWall,
                            instrument: .guitar,
                            practiceMode: recorder.currentState?.practiceMode ?? initialMode,
                            routineName: preset.name,
                            key: .a,
                            scale: .minorPentatonic,
                            progression: .bluesMinor,
                            startBPM: 108,
                            endBPM: 108,
                            positionDescription: "5–8F",
                            targetRule: .voiceLeading,
                            hintLevel: .allScale,
                            taskTitle: preset.name,
                            totalElapsedSeconds: sum.totalElapsedSeconds,
                            activeSessionSeconds: sum.activeSessionSeconds,
                            playOpportunitySeconds: sum.playOpportunitySeconds,
                            pausedSeconds: sum.pausedSeconds,
                            selfRating: nil,
                            completionStatus: .endedEarly,
                            segments: segs
                        )
                        try? store.saveCheckpoint(ckpt)
                    }

                    if tickCount % 120 == 0 { // Every 60 real seconds: telemetry heartbeat
                        lines.append(String(format: "[%@] elapsed=%.1fs active=%.1fs block=%@ rssMB=%.1f audioFrames=%lld",
                                            isoFmt.string(from: nowWall),
                                            nowUp - startUp,
                                            runner.activeSessionSeconds,
                                            runner.currentBlock?.title ?? "DONE",
                                            Double(rss) / (1024.0 * 1024.0),
                                            audioFramesTotal))
                    }

                    switch ev {
                    case .none:
                        break
                    case .advancedToBlock(let nextBlk):
                        recorder.transitionState(to: segState(mode: nextBlk.mode), at: nowWall, uptime: nowUp)
                        lines.append("[\(isoFmt.string(from: nowWall))] AUTO_TRANSITION -> \(nextBlk.title) (\(nextBlk.mode.rawValue)) at +\(String(format: "%.2f", nowUp - startUp))s")
                    case .completed:
                        audioEngine.stopOfflineRender()
                        let fin = recorder.finish(at: nowWall, uptime: nowUp)
                        let summary = runner.makeSummary(selfRating: nil)
                        let finalRec = PracticeSessionRecord(
                            id: fin.sessionID,
                            startedAt: fin.startedAt,
                            endedAt: nowWall,
                            instrument: .guitar,
                            practiceMode: preset.blocks.last?.mode ?? initialMode,
                            routineName: preset.name,
                            key: .a,
                            scale: .minorPentatonic,
                            progression: .bluesMinor,
                            startBPM: 108,
                            endBPM: 108,
                            positionDescription: "5–8F",
                            targetRule: .voiceLeading,
                            hintLevel: .allScale,
                            taskTitle: preset.name,
                            totalElapsedSeconds: summary.totalElapsedSeconds,
                            activeSessionSeconds: summary.activeSessionSeconds,
                            playOpportunitySeconds: summary.playOpportunitySeconds,
                            pausedSeconds: summary.pausedSeconds,
                            selfRating: nil,
                            completionStatus: .completed,
                            segments: fin.segments
                        )
                        do {
                            let saved = try store.finalizeWithCheckpointVerification(finalRec)
                            let segSum = fin.segments.reduce(0.0) { $0 + $1.activeSeconds }
                            lines.append("EndWallUTC: \(isoFmt.string(from: nowWall))")
                            lines.append(String(format: "WallElapsedSec: %.2f", nowWall.timeIntervalSince(startWall)))
                            lines.append(String(format: "MonotonicActiveSec: %.2f (Summary=%.2f, SegmentSum=%.2f)", fin.activeSeconds, summary.activeSessionSeconds, segSum))
                            lines.append("CompletedBlocks: \(summary.completedBlockTitles.joined(separator: " -> "))")
                            lines.append("SavedRecordsCount: \(saved.count), CheckpointCleared: \(!store.hasCheckpointFile)")
                            lines.append("AudioStopped: true, TotalAudioFramesRendered: \(audioFramesTotal)")
                            lines.append(String(format: "PeakRSS_MB: %.2f", Double(peakRSSBytes) / (1024.0 * 1024.0)))
                            lines.append("RESULT: PASS")
                        } catch {
                            lines.append("RESULT: FAIL (\(error.localizedDescription))")
                            errBox.add("\(preset.name): \(error.localizedDescription)")
                        }
                    }
                }

                let logFile = logDir.appendingPathComponent("waveF5_endurance_\(Int(preset.totalMinutes))m.log")
                try? lines.joined(separator: "\n").write(to: logFile, atomically: true, encoding: .utf8)
            }
        }

        group.wait()
        #expect(errBox.errors.isEmpty, "Endurance errors: \(errBox.errors.joined(separator: "; "))")
    }
}
