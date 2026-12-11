package app.capgo.ocr

import com.getcapacitor.JSArray
import com.getcapacitor.JSObject
import com.getcapacitor.Plugin
import com.getcapacitor.PluginCall
import com.getcapacitor.PluginMethod
import com.getcapacitor.annotation.CapacitorPlugin

@CapacitorPlugin(name = "Ocr")
class OcrPlugin : Plugin() {
    private val pluginVersion = "9.0.0"
    private val implementation = Ocr()

    @PluginMethod
    fun recognizeText(call: PluginCall) {
        val path = call.getString("path")
        val base64 = call.getString("base64")
        val script = call.getString("script")

        implementation.recognizeText(
            context = context,
            path = path,
            base64 = base64,
            script = script,
            onSuccess = { result ->
                call.resolve(result)
            },
            onError = { exception ->
                call.reject(exception.message ?: "OCR text recognition failed.", exception)
            }
        )
    }

    @PluginMethod
    fun getSupportedLanguages(call: PluginCall) {
        val languages = JSArray()
        implementation.getSupportedLanguages().forEach { language ->
            languages.put(language)
        }

        val ret = JSObject().apply {
            put("languages", languages)
        }
        call.resolve(ret)
    }

    @PluginMethod
    fun isSupported(call: PluginCall) {
        val ret = JSObject().apply {
            put("supported", implementation.isSupported())
        }
        call.resolve(ret)
    }

    @PluginMethod
    fun getPluginVersion(call: PluginCall) {
        val ret = JSObject().apply {
            put("version", pluginVersion)
        }
        call.resolve(ret)
    }

    override fun handleOnDestroy() {
        implementation.close()
        super.handleOnDestroy()
    }
}
