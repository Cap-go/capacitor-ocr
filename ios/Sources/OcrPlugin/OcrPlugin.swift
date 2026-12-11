import Capacitor
import Foundation

@objc(OcrPlugin)
public class OcrPlugin: CAPPlugin, CAPBridgedPlugin {
    private let pluginVersion: String = "9.0.0"

    public let identifier = "OcrPlugin"
    public let jsName = "Ocr"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "recognizeText", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getSupportedLanguages", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "isSupported", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getPluginVersion", returnType: CAPPluginReturnPromise)
    ]

    private let implementation = Ocr()

    @objc func recognizeText(_ call: CAPPluginCall) {
        let path = call.getString("path")
        let base64 = call.getString("base64")
        let recognitionLevel = call.getString("recognitionLevel")
        let languages = call.getArray("languages", String.self)
        let usesLanguageCorrection = call.getBool("usesLanguageCorrection") ?? true

        let options = OcrRequestOptions(
            path: path,
            base64: base64,
            recognitionLevel: recognitionLevel,
            languages: languages,
            usesLanguageCorrection: usesLanguageCorrection
        )

        implementation.recognizeText(options: options) { result in
            switch result {
            case .success(let payload):
                call.resolve(payload)
            case .failure(let error):
                call.reject(error.localizedDescription)
            }
        }
    }

    @objc func getSupportedLanguages(_ call: CAPPluginCall) {
        let recognitionLevel = call.getString("recognitionLevel")
        do {
            let languages = try implementation.getSupportedLanguages(recognitionLevel: recognitionLevel)
            call.resolve([
                "languages": languages
            ])
        } catch {
            call.reject(error.localizedDescription)
        }
    }

    @objc func isSupported(_ call: CAPPluginCall) {
        call.resolve([
            "supported": implementation.isSupported()
        ])
    }

    @objc func getPluginVersion(_ call: CAPPluginCall) {
        call.resolve([
            "version": self.pluginVersion
        ])
    }
}
