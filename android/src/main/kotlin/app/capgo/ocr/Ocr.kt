package app.capgo.ocr

import android.content.Context
import android.graphics.BitmapFactory
import android.graphics.Rect
import android.net.Uri
import android.util.Base64
import com.getcapacitor.JSArray
import com.getcapacitor.JSObject
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.Text
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.TextRecognizerOptionsInterface
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import java.io.File
import java.io.FileNotFoundException
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

data class BoundingBoxData(
    val left: Int,
    val top: Int,
    val width: Int,
    val height: Int
) {
    fun toJSObject(): JSObject = JSObject().apply {
        put("left", left)
        put("top", top)
        put("width", width)
        put("height", height)
    }
}

class Ocr {
    private val recognizers = ConcurrentHashMap<String, TextRecognizer>()
    private val executor: ExecutorService = Executors.newSingleThreadExecutor()

    companion object {
        private val SUPPORTED_SCRIPTS = setOf("latin", "chinese", "devanagari", "japanese", "korean")

        private val OPTIONAL_SCRIPT_OPTION_BUILDERS = mapOf(
            "chinese" to "com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions\$Builder",
            "devanagari" to "com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions\$Builder",
            "japanese" to "com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions\$Builder",
            "korean" to "com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions\$Builder"
        )

        private val LATIN_LANGUAGES = listOf(
            "en", "es", "fr", "de", "it", "pt", "nl", "pl", "sv", "no", "da", "fi",
            "cs", "ro", "tr", "id", "ms", "vi", "ca", "hr", "hu", "sk", "sl"
        )

        fun stripDataUriPrefix(raw: String): String {
            val trimmed = raw.trim()
            if (trimmed.lowercase(Locale.ROOT).startsWith("data:")) {
                val commaIndex = trimmed.indexOf(',')
                if (commaIndex >= 0) {
                    return trimmed.substring(commaIndex + 1).trim()
                }
            }
            return trimmed
        }

        fun normalizeScript(rawScript: String?): String {
            val normalized = rawScript?.trim()?.lowercase(Locale.ROOT)
            if (normalized.isNullOrEmpty()) {
                return "latin"
            }
            if (normalized !in SUPPORTED_SCRIPTS) {
                throw IllegalArgumentException(
                    "Unsupported OCR script '$rawScript'. Supported scripts: ${SUPPORTED_SCRIPTS.joinToString(", ")}."
                )
            }
            return normalized
        }

        fun mapBoundingBox(left: Int, top: Int, right: Int, bottom: Int): BoundingBoxData {
            val safeLeft = maxOf(0, left)
            val safeTop = maxOf(0, top)
            val width = maxOf(0, right - left)
            val height = maxOf(0, bottom - top)
            return BoundingBoxData(
                left = safeLeft,
                top = safeTop,
                width = width,
                height = height
            )
        }

        fun mapRect(rect: Rect?): BoundingBoxData {
            if (rect == null) {
                return BoundingBoxData(0, 0, 0, 0)
            }
            return mapBoundingBox(rect.left, rect.top, rect.right, rect.bottom)
        }

        fun averageConfidence(values: List<Double>): Double? {
            val finiteValues = values.filter { !it.isNaN() && !it.isInfinite() }
            if (finiteValues.isEmpty()) {
                return null
            }
            return finiteValues.sum() / finiteValues.size
        }
    }

    fun isSupported(): Boolean = true

    fun getSupportedLanguages(): List<String> {
        val languages = mutableListOf<String>()
        languages.addAll(LATIN_LANGUAGES)
        if (isOptionalScriptAvailable("chinese")) languages.add("zh")
        if (isOptionalScriptAvailable("devanagari")) languages.add("hi")
        if (isOptionalScriptAvailable("japanese")) languages.add("ja")
        if (isOptionalScriptAvailable("korean")) languages.add("ko")
        return languages
    }

    fun recognizeText(
        context: Context,
        path: String?,
        base64: String?,
        script: String?,
        onSuccess: (JSObject) -> Unit,
        onError: (Exception) -> Unit
    ) {
        executor.execute {
            try {
                val normalizedScript = normalizeScript(script)
                val inputImage = loadInputImage(context, path, base64)
                val recognizer = getOrCreateRecognizer(normalizedScript)

                recognizer.process(inputImage)
                    .addOnSuccessListener { visionText ->
                        onSuccess(mapVisionText(visionText))
                    }
                    .addOnFailureListener { exception ->
                        onError(exception)
                    }
            } catch (exception: Exception) {
                onError(exception)
            }
        }
    }

    fun close() {
        recognizers.values.forEach { recognizer ->
            try {
                recognizer.close()
            } catch (_: Exception) {
                // Ignore close failures during teardown
            }
        }
        recognizers.clear()
        executor.shutdown()
    }

    private fun isOptionalScriptAvailable(script: String): Boolean {
        val className = OPTIONAL_SCRIPT_OPTION_BUILDERS[script] ?: return false
        return try {
            Class.forName(className)
            true
        } catch (_: ClassNotFoundException) {
            false
        }
    }

    private fun getOrCreateRecognizer(script: String): TextRecognizer {
        return recognizers.computeIfAbsent(script) { key ->
            when (key) {
                "latin" -> TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                else -> createOptionalScriptRecognizer(key)
            }
        }
    }

    private fun createOptionalScriptRecognizer(script: String): TextRecognizer {
        val builderClassName = OPTIONAL_SCRIPT_OPTION_BUILDERS[script]
            ?: throw IllegalArgumentException("Unsupported OCR script '$script'.")

        return try {
            val builderClass = Class.forName(builderClassName)
            val builder = builderClass.getDeclaredConstructor().newInstance()
            val options = builderClass.getMethod("build").invoke(builder) as TextRecognizerOptionsInterface
            TextRecognition.getClient(options)
        } catch (_: ClassNotFoundException) {
            throw IllegalStateException(
                "ML Kit '$script' script recognizer is not installed. Add " +
                    "'com.google.mlkit:text-recognition-$script:16.0.1' to android/app/build.gradle."
            )
        } catch (exception: Exception) {
            throw IllegalStateException(
                "Failed to initialize ML Kit '$script' script recognizer: ${exception.message}",
                exception
            )
        }
    }

    private fun loadInputImage(context: Context, path: String?, base64: String?): InputImage {
        if (!base64.isNullOrBlank()) {
            val cleaned = stripDataUriPrefix(base64)
            val bytes = try {
                Base64.decode(cleaned, Base64.DEFAULT)
            } catch (exception: IllegalArgumentException) {
                throw IllegalArgumentException(
                    "The provided 'base64' string could not be decoded into valid image bytes.",
                    exception
                )
            }
            val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                ?: throw IllegalArgumentException("The provided 'base64' string could not be decoded into a valid image.")
            return InputImage.fromBitmap(bitmap, 0)
        }

        if (!path.isNullOrBlank()) {
            val trimmedPath = path.trim()
            val lower = trimmedPath.lowercase(Locale.ROOT)
            if (lower.startsWith("content://")) {
                return InputImage.fromFilePath(context, Uri.parse(trimmedPath))
            }
            if (lower.startsWith("file://")) {
                val uri = Uri.parse(trimmedPath)
                val filePath = uri.path
                if (filePath != null && !File(filePath).exists()) {
                    throw FileNotFoundException("Could not load image from path: $trimmedPath")
                }
                return InputImage.fromFilePath(context, uri)
            }

            val file = File(trimmedPath)
            if (!file.exists()) {
                throw FileNotFoundException("Could not load image from path: $trimmedPath")
            }
            return InputImage.fromFilePath(context, Uri.fromFile(file))
        }

        throw IllegalArgumentException("Either 'path' or 'base64' must be provided.")
    }

    private fun mapVisionText(visionText: Text): JSObject {
        val blocksArray = JSArray()

        for (block in visionText.textBlocks) {
            val linesArray = JSArray()
            val lineConfidences = mutableListOf<Double>()

            for (line in block.lines) {
                val elementsArray = JSArray()

                for (element in line.elements) {
                    val elementConfidence = element.confidence.toDouble()
                    val elementObj = JSObject().apply {
                        put("text", element.text)
                        if (!elementConfidence.isNaN()) {
                            put("confidence", elementConfidence)
                        }
                        put("boundingBox", mapRect(element.boundingBox).toJSObject())
                    }
                    elementsArray.put(elementObj)
                }

                val lineConfidence = line.confidence.toDouble()
                if (!lineConfidence.isNaN()) {
                    lineConfidences.add(lineConfidence)
                }

                val lineObj = JSObject().apply {
                    put("text", line.text)
                    if (!lineConfidence.isNaN()) {
                        put("confidence", lineConfidence)
                    }
                    put("boundingBox", mapRect(line.boundingBox).toJSObject())
                    put("elements", elementsArray)
                }
                linesArray.put(lineObj)
            }

            val blockConfidence = averageConfidence(lineConfidences)
            val blockObj = JSObject().apply {
                put("text", block.text)
                if (blockConfidence != null) {
                    put("confidence", blockConfidence)
                }
                put("boundingBox", mapRect(block.boundingBox).toJSObject())
                put("lines", linesArray)
            }
            blocksArray.put(blockObj)
        }

        return JSObject().apply {
            put("text", visionText.text)
            put("blocks", blocksArray)
        }
    }
}
