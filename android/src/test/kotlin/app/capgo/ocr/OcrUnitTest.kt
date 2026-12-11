package app.capgo.ocr

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class OcrUnitTest {
    @Test
    fun stripDataUriPrefix_stripsStandardImageDataUris() {
        assertEquals(
            "iVBORw0KGgo=",
            Ocr.stripDataUriPrefix("data:image/png;base64,iVBORw0KGgo=")
        )
        assertEquals(
            "/9j/4AAQ==",
            Ocr.stripDataUriPrefix("  DATA:IMAGE/JPEG;BASE64, /9j/4AAQ== \n")
        )
        assertEquals(
            "iVBORw0KGgo=",
            Ocr.stripDataUriPrefix("  iVBORw0KGgo=  ")
        )
    }

    @Test
    fun mapBoundingBox_computesExactWidthAndHeight() {
        val box = Ocr.mapBoundingBox(left = 40, top = 120, right = 260, bottom = 185)
        assertEquals(40, box.left)
        assertEquals(120, box.top)
        assertEquals(220, box.width)
        assertEquals(65, box.height)
    }

    @Test
    fun mapBoundingBox_clampsNegativeAndInvertedCoordinates() {
        val box = Ocr.mapBoundingBox(left = -10, top = -5, right = -20, bottom = -10)
        assertEquals(0, box.left)
        assertEquals(0, box.top)
        assertEquals(0, box.width)
        assertEquals(0, box.height)
    }

    @Test
    fun averageConfidence_computesMeanIgnoringNaN() {
        val avg = Ocr.averageConfidence(listOf(0.8, 1.0, Double.NaN))
        assertEquals(0.9, avg ?: 0.0, 0.0001)
        assertNull(Ocr.averageConfidence(emptyList()))
        assertNull(Ocr.averageConfidence(listOf(Double.NaN)))
    }

    @Test
    fun normalizeScript_handlesDefaultsAndValidation() {
        assertEquals("latin", Ocr.normalizeScript(null))
        assertEquals("latin", Ocr.normalizeScript("  "))
        assertEquals("japanese", Ocr.normalizeScript("Japanese"))
        assertEquals("korean", Ocr.normalizeScript("korean"))

        var threw = false
        try {
            Ocr.normalizeScript("klingon")
        } catch (_: IllegalArgumentException) {
            threw = true
        }
        assertTrue(threw)
    }
}
