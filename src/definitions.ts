/**
 * Script family used by Google ML Kit text recognition on Android.
 *
 * The base plugin bundles the `'latin'` recognizer (`com.google.mlkit:text-recognition:16.0.1`).
 * Other scripts require adding the corresponding optional ML Kit artifact to your Android app's
 * `android/app/build.gradle`.
 */
export type OcrScript = 'latin' | 'chinese' | 'devanagari' | 'japanese' | 'korean';

/**
 * Recognition accuracy/speed trade-off used by Apple Vision on iOS.
 */
export type OcrRecognitionLevel = 'accurate' | 'fast';

/**
 * Axis-aligned bounding box in image pixel coordinates with origin at the top-left corner `(0, 0)`.
 */
export interface BoundingBox {
  /**
   * Distance from the left edge of the image in pixels.
   */
  left: number;

  /**
   * Distance from the top edge of the image in pixels.
   */
  top: number;

  /**
   * Width of the bounding box in pixels.
   */
  width: number;

  /**
   * Height of the bounding box in pixels.
   */
  height: number;
}

/**
 * A single recognized word or token inside a text line.
 */
export interface TextElement {
  /**
   * Recognized text content of the element.
   */
  text: string;

  /**
   * Recognition confidence score between `0` and `1`, when provided by the native engine.
   */
  confidence?: number;

  /**
   * Bounding box of the element in top-left image pixel coordinates.
   */
  boundingBox: BoundingBox;
}

/**
 * A single horizontal or tilted line of recognized text inside a text block.
 */
export interface TextLine {
  /**
   * Recognized text content of the line.
   */
  text: string;

  /**
   * Recognition confidence score between `0` and `1`, when provided by the native engine.
   */
  confidence?: number;

  /**
   * Bounding box of the line in top-left image pixel coordinates.
   */
  boundingBox: BoundingBox;

  /**
   * Word/token elements detected within this line.
   */
  elements: TextElement[];
}

/**
 * A logical paragraph or region of recognized text.
 */
export interface TextBlock {
  /**
   * Combined recognized text content of the block.
   */
  text: string;

  /**
   * Recognition confidence score between `0` and `1`, when available.
   */
  confidence?: number;

  /**
   * Bounding box of the block in top-left image pixel coordinates.
   */
  boundingBox: BoundingBox;

  /**
   * Lines of text belonging to this block.
   */
  lines: TextLine[];
}

/**
 * Options for `Ocr.recognizeText()`.
 *
 * Provide either `path` or `base64`. If both are provided, `base64` takes precedence.
 */
export interface RecognizeTextOptions {
  /**
   * Local filesystem path, `file://` URL, or Android `content://` URI to an image file.
   */
  path?: string;

  /**
   * Base64-encoded image data, with or without a `data:image/...;base64,` data-URI prefix.
   */
  base64?: string;

  /**
   * Recognition level for Apple Vision on iOS. Ignored on Android.
   *
   * @default 'accurate'
   */
  recognitionLevel?: OcrRecognitionLevel;

  /**
   * Preferred BCP-47 language codes (for example `['en-US', 'fr-FR']`) for Apple Vision on iOS.
   * Ignored on Android, where script selection is controlled by `script`.
   */
  languages?: string[];

  /**
   * Whether Apple Vision should apply language-model correction on iOS.
   * Set to `false` for machine-readable codes such as passport MRZ lines, serial numbers, or SKUs.
   * Ignored on Android.
   *
   * @default true
   */
  usesLanguageCorrection?: boolean;

  /**
   * Target script recognizer for Google ML Kit on Android. Ignored on iOS.
   *
   * @default 'latin'
   */
  script?: OcrScript;
}

/**
 * Result returned by `Ocr.recognizeText()`.
 */
export interface RecognizeTextResult {
  /**
   * Full recognized text across all blocks, joined by newlines.
   */
  text: string;

  /**
   * Structured text blocks containing lines, elements, confidence scores, and bounding boxes.
   */
  blocks: TextBlock[];
}

/**
 * Options for `Ocr.getSupportedLanguages()`.
 */
export interface GetSupportedLanguagesOptions {
  /**
   * Recognition level to query on iOS. Ignored on Android.
   *
   * @default 'accurate'
   */
  recognitionLevel?: OcrRecognitionLevel;
}

/**
 * Supported language tags returned by `Ocr.getSupportedLanguages()`.
 */
export interface GetSupportedLanguagesResult {
  /**
   * List of BCP-47 language codes supported by the on-device recognizer.
   */
  languages: string[];
}

/**
 * Capability check payload returned by `Ocr.isSupported()`.
 */
export interface IsSupportedResult {
  /**
   * `true` when on-device OCR is supported on the current platform (`iOS` and `Android`), `false` on web.
   */
  supported: boolean;
}

/**
 * Plugin version payload returned by `Ocr.getPluginVersion()`.
 */
export interface PluginVersionResult {
  /**
   * Version identifier returned by the platform implementation.
   */
  version: string;
}

/**
 * Offline on-device OCR text recognition plugin powered by Apple Vision on iOS
 * and Google ML Kit on Android.
 */
export interface OcrPlugin {
  /**
   * Run offline on-device OCR on an image provided via local path, URI, or Base64 string.
   */
  recognizeText(options: RecognizeTextOptions): Promise<RecognizeTextResult>;

  /**
   * Return the list of BCP-47 language tags supported by the native OCR engine.
   */
  getSupportedLanguages(options?: GetSupportedLanguagesOptions): Promise<GetSupportedLanguagesResult>;

  /**
   * Check whether offline on-device OCR is supported on the current platform.
   */
  isSupported(): Promise<IsSupportedResult>;

  /**
   * Return the native or web plugin version identifier.
   */
  getPluginVersion(): Promise<PluginVersionResult>;
}
