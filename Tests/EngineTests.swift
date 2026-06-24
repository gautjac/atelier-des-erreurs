import XCTest
import AppKit
@testable import AtelierDesErreurs

final class TextMutationTests: XCTestCase {

    let sample = "Le vieux pêcheur regardait la mer grise. Il pensait à son fils. Demain, il partirait pour toujours."

    func testSplitSentencesKeepsTerminators() {
        let s = TextMutationEngine.splitSentences(sample)
        XCTAssertEqual(s.count, 3)
        XCTAssertTrue(s[0].hasSuffix("."))
    }

    func testCutFirstSentenceDropsOne() {
        let out = TextMutationEngine.apply(.cutFirstSentence, to: sample)
        XCTAssertFalse(out.contains("vieux pêcheur"))
        XCTAssertTrue(out.contains("son fils"))
    }

    func testCutLastSentenceDropsLast() {
        let out = TextMutationEngine.apply(.cutLastSentence, to: sample)
        XCTAssertFalse(out.contains("pour toujours"))
        XCTAssertTrue(out.contains("vieux pêcheur"))
    }

    func testReverseSentencesPutsLastFirst() {
        let out = TextMutationEngine.apply(.reverseSentences, to: sample)
        XCTAssertTrue(out.hasPrefix("Demain"))
    }

    func testLowercaseAll() {
        let out = TextMutationEngine.apply(.lowercaseAll, to: sample)
        XCTAssertEqual(out, sample.lowercased())
        XCTAssertFalse(out.contains("Le "))
    }

    func testHalveOddKeepsFirstAndThird() {
        let out = TextMutationEngine.apply(.halveOddSentences, to: sample)
        XCTAssertTrue(out.contains("vieux pêcheur"))
        XCTAssertTrue(out.contains("pour toujours"))
        XCTAssertFalse(out.contains("son fils"))
    }

    func testStripConjunctionsRemovesEt() {
        let text = "Il marche et il parle, mais il ment."
        let out = TextMutationEngine.apply(.stripConjunctions, to: text)
        XCTAssertFalse(out.lowercased().split(separator: " ").contains("et"))
        XCTAssertFalse(out.lowercased().split(separator: " ").contains("mais"))
    }

    func testStripModifiersRemovesAdverb() {
        let text = "Il marchait vraiment lentement."
        let out = TextMutationEngine.apply(.stripModifiers, to: text)
        XCTAssertFalse(out.lowercased().contains("vraiment"))
        XCTAssertFalse(out.lowercased().contains("lentement"))
    }

    func testOneSentenceFusesToSingleTerminator() {
        let out = TextMutationEngine.apply(.oneSentence, to: sample)
        let terminators = out.filter { ".!?".contains($0) }
        XCTAssertEqual(terminators.count, 1)
    }

    func testMutateProducesDistinctNonEmptyVariants() {
        let variants = TextMutationEngine.mutate(sample)
        XCTAssertGreaterThanOrEqual(variants.count, 8)
        for v in variants {
            XCTAssertFalse(v.text.trimmingCharacters(in: .whitespaces).isEmpty)
            XCTAssertNotEqual(v.text, sample)
        }
    }

    func testMutateIsDeterministic() {
        let a = TextMutationEngine.mutate(sample).map { $0.text }
        let b = TextMutationEngine.mutate(sample).map { $0.text }
        XCTAssertEqual(a, b)
    }

    func testEmptyInputYieldsNoVariants() {
        XCTAssertTrue(TextMutationEngine.mutate("   \n  ").isEmpty)
    }
}

final class ImageMutationTests: XCTestCase {

    /// Build a small solid-color test image with stdlib only.
    private func makeImage(_ size: NSSize = NSSize(width: 64, height: 64)) -> NSImage {
        let img = NSImage(size: size)
        img.lockFocus()
        NSColor(red: 0.3, green: 0.6, blue: 0.9, alpha: 1).setFill()
        NSRect(origin: .zero, size: size).fill()
        NSColor.orange.setFill()
        NSRect(x: 4, y: 4, width: 20, height: 20).fill()
        img.unlockFocus()
        return img
    }

    func testGeneratesAllTenMistakes() {
        let engine = ImageMutationEngine()
        let variants = engine.mutate(makeImage())
        XCTAssertEqual(variants.count, ImageMistake.allCases.count)
        let kinds = Set(variants.map { $0.mistake })
        XCTAssertEqual(kinds.count, ImageMistake.allCases.count)
    }

    func testVariantsHaveValidImages() {
        let engine = ImageMutationEngine()
        for v in engine.mutate(makeImage()) {
            XCTAssertGreaterThan(v.image.size.width, 0)
            XCTAssertGreaterThan(v.image.size.height, 0)
            XCTAssertNotNil(v.image.pngData())
        }
    }

    func testRenderFullProducesImage() {
        let engine = ImageMutationEngine()
        let src = makeImage()
        for mistake in ImageMistake.allCases {
            XCTAssertNotNil(engine.renderFull(mistake, from: src), "\(mistake) failed")
        }
    }

    func testEveryMistakeHasLabelAndRationale() {
        for m in ImageMistake.allCases {
            XCTAssertFalse(m.code.isEmpty)
            XCTAssertFalse(m.rationale.isEmpty)
        }
    }

    func testJPEGExportForClaudeIsSmall() {
        let big = makeImage(NSSize(width: 4000, height: 3000))
        let jpeg = big.jpegData(maxEdge: 768)
        XCTAssertNotNil(jpeg)
        // Downscaled JPEG should be comfortably under a few hundred KB.
        XCTAssertLessThan(jpeg!.count, 400_000)
    }
}

final class AIMetadataTests: XCTestCase {
    func testAIMutationKindsHaveCopy() {
        for k in AIMutationKind.allCases {
            XCTAssertFalse(k.code.isEmpty)
            XCTAssertFalse(k.rationale.isEmpty)
            XCTAssertFalse(k.instruction.isEmpty)
        }
    }
}
