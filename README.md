# @capgo/capacitor-ocr

<a href="https://capgo.app/?ref=plugin_ocr"><img src="https://capgo.app/readme-banner.svg?repo=Cap-go/capacitor-ocr" alt="Capgo - Build Capacitor apps with AI, ship updates instantly" /></a>

<div align="center">
  <p><b>Capgo</b>: push fixes to your Capacitor users in minutes, build signed iOS and Android apps without a Mac, and roll back in one click.</p>
  <h2><a href="https://capgo.app/register/?ref=plugin_ocr">➡️ Get started for free</a></h2>
  <p>14-day unlimited free trial. No credit card required</p>
</div>

> 🤖 **Building with an AI coding agent?** Install [Capgo skills](https://capgo.app/skills/?ref=plugin_ocr) so Claude Code, Codex, Cursor, Copilot, or Gemini CLI know how to install and use `@capgo/capacitor-ocr` in your Capacitor app: `npx skills add Cap-go/capgo-skills`. Then ask your agent: *"Add @capgo/capacitor-ocr to my Capacitor app and wire it up."* [Agent setup guides](https://capgo.app/agents/?ref=plugin_ocr) · [Hosted MCP](https://capgo.app/docs/ai/mcp/?ref=plugin_ocr)

Offline on-device OCR text recognition for Capacitor 9 powered by **Apple Vision** (`VNRecognizeTextRequest`) on iOS and **Google ML Kit** (`com.google.mlkit:text-recognition:16.0.1`, 16 KB page-size safe) on Android.

## Built and maintained with AI

We build, improve and fix our plugins with heavy use of AI, so issues usually get fixed in under a day and pull requests get feedback the same day. A human still reviews, tests and merges 50+ pull requests daily.

- Most plugin issues get a fix pull request the same day, often within a couple of hours, and are usually resolved in one to two days.
- Every pull request goes through our AI review system, usually within minutes.
- Our AI pre-checks tests, code review, conventions and security, then a human reviews, tests and merges.
- A human, Martin, reviews, tests and merges 50+ pull requests every day.
- In the last 90 days, 95% of plugin issues were resolved.

[Learn more about how we build with AI](https://capgo.app/docs/plugins/ai-engineering/)

## Features

- **100% offline & on-device:** Zero cloud API keys, zero network latency, and full data privacy for sensitive receipts, passports, and documents.
- **Native engines on every platform:** Apple Vision (`VNRecognizeTextRequest`) on iOS 16+ and Google ML Kit Text Recognition (`16.0.1`) on Android (16 KB memory page-size compliant).
- **Flexible image inputs:** Pass a local filesystem path, `file://` URL, Android `content://` URI, or Base64 string (with or without `data:image/...;base64,` prefix).
- **Structured output:** Returns full recognized `text` plus `blocks` -> `lines` -> `elements` with top-left pixel `boundingBox` (`left`, `top`, `width`, `height`) and `confidence` scores.
- **Tunable accuracy & languages:** Choose `'accurate'` or `'fast'` recognition, pass preferred BCP-47 languages, toggle language correction for MRZ/serial codes, and select Android ML Kit scripts (`latin`, `chinese`, `devanagari`, `japanese`, `korean`).

## Compatibility

| Plugin version | Capacitor compatibility | Maintained |
| -------------- | ----------------------- | ---------- |
| v9.\*.\*       | v9.\*.\*                | ✅         |
| v8.\*.\*       | v8.\*.\*                | On demand  |

- Capacitor 9 requires Node.js 24+, iOS 16+, and Android `minSdk` 26 / `compileSdk` 37.

## Install

You can use our AI-Assisted Setup to install the plugin. Add the Capgo skills to your AI tool using the following command:

```bash
npx skills add https://github.com/cap-go/capacitor-skills --skill capacitor-plugins
```

Then use the following prompt:

```text
Use the `capacitor-plugins` skill from `cap-go/capacitor-skills` to install the `@capgo/capacitor-ocr` plugin in my project.
```

If you prefer Manual Setup, install the plugin and sync your native projects:

```bash
npm install @capgo/capacitor-ocr
npx cap sync
```

Or with Bun:

```bash
bun add @capgo/capacitor-ocr
bunx cap sync
```

## Quick Usage

```typescript
import { Ocr } from '@capgo/capacitor-ocr';

const { supported } = await Ocr.isSupported();

if (supported) {
  const result = await Ocr.recognizeText({
    path: '/path/to/photo.jpg',
    recognitionLevel: 'accurate',
    languages: ['en-US'],
    usesLanguageCorrection: true,
    script: 'latin',
  });

  console.log(result.text);

  for (const block of result.blocks) {
    for (const line of block.lines) {
      console.log(line.text, line.confidence, line.boundingBox);
    }
  }
}
```

### Recognizing from a Base64 string

Both raw Base64 strings and `data:image/...;base64,...` data URIs are accepted:

```typescript
import { Ocr } from '@capgo/capacitor-ocr';

const result = await Ocr.recognizeText({
  base64: 'data:image/jpeg;base64,/9j/4AAQSkZJRgABAQ...',
});
```

## Common Workflows

### Receipt Scanning

Because `boundingBox` uses unified top-left image pixel coordinates on both iOS and Android, you can group lines sitting on the same horizontal row (for example, an item name on the left and its price on the right):

```typescript
import { Ocr } from '@capgo/capacitor-ocr';

async function parseReceipt(imagePath: string) {
  const { blocks } = await Ocr.recognizeText({
    path: imagePath,
    recognitionLevel: 'accurate',
    usesLanguageCorrection: true,
  });

  const lines = blocks
    .flatMap((block) => block.lines)
    .sort((a, b) => a.boundingBox.top - b.boundingBox.top);

  const rows: typeof lines[] = [];
  for (const line of lines) {
    const row = rows.find(
      (existing) => Math.abs(existing[0].boundingBox.top - line.boundingBox.top) < Math.max(12, line.boundingBox.height * 0.6),
    );
    if (row) {
      row.push(line);
      row.sort((a, b) => a.boundingBox.left - b.boundingBox.left);
    } else {
      rows.push([line]);
    }
  }

  return rows.map((row) => row.map((l) => l.text).join('  '));
}
```

### Passport & ID MRZ Scanning

Disable language correction when reading machine-readable zones (MRZ), serial numbers, IBANs, or license plates so the recognizer does not autocorrect uppercase codes into dictionary words:

```typescript
import { Ocr } from '@capgo/capacitor-ocr';

async function readMrz(imagePath: string) {
  const { blocks } = await Ocr.recognizeText({
    path: imagePath,
    recognitionLevel: 'accurate',
    usesLanguageCorrection: false,
    languages: ['en-US'],
  });

  const mrzLines = blocks
    .flatMap((block) => block.lines)
    .map((line) => line.text.replace(/\s+/g, '').toUpperCase())
    .filter((line) => /^[A-Z0-9<]{30,44}$/.test(line));

  return mrzLines;
}
```

### Document Scanning with `@capacitor/camera`

Pair `@capgo/capacitor-ocr` with `@capacitor/camera` (or a document scanner) to extract text from captured pages completely offline:

```typescript
import { Camera, CameraResultType, CameraSource } from '@capacitor/camera';
import { Ocr } from '@capgo/capacitor-ocr';

async function scanDocument() {
  const photo = await Camera.getPhoto({
    quality: 90,
    source: CameraSource.Camera,
    resultType: CameraResultType.Uri,
  });

  if (!photo.path) {
    return null;
  }

  return Ocr.recognizeText({
    path: photo.path,
    recognitionLevel: 'accurate',
  });
}
```

## Platform Notes

### iOS (Apple Vision)

- Uses Apple's built-in `Vision` framework (`VNRecognizeTextRequest`) on iOS 16+.
- Adds zero third-party native SDK size to your IPA and requires no extra permissions beyond accessing the image file you pass.
- Automatically handles EXIF / `UIImage.Orientation` metadata and converts Vision's bottom-left normalized coordinates into top-left pixel coordinates matching Android.
- Call `Ocr.getSupportedLanguages({ recognitionLevel: 'accurate' })` to query the exact BCP-47 languages supported by the current iOS device.

### Android (Google ML Kit)

- Bundles Google ML Kit Latin text recognition (`com.google.mlkit:text-recognition:16.0.1`), which is 16 KB page-size compliant for Android 15+ devices.
- Supports `content://` URIs, `file://` URLs, absolute local paths, and Base64 images.
- To recognize **Chinese**, **Devanagari**, **Japanese**, or **Korean** scripts on Android, add the matching optional ML Kit dependency to your app's `android/app/build.gradle`:

```gradle
dependencies {
    // Add only the non-Latin scripts your app needs:
    implementation 'com.google.mlkit:text-recognition-chinese:16.0.1'
    implementation 'com.google.mlkit:text-recognition-devanagari:16.0.1'
    implementation 'com.google.mlkit:text-recognition-japanese:16.0.1'
    implementation 'com.google.mlkit:text-recognition-korean:16.0.1'
}
```

Then pass `script: 'japanese'` (or `'chinese'`, `'devanagari'`, `'korean'`) to `Ocr.recognizeText()`.

### Web

- `Ocr.isSupported()` resolves to `{ supported: false }`.
- `Ocr.getSupportedLanguages()` resolves to `{ languages: [] }`.
- `Ocr.recognizeText()` rejects with an unimplemented error so apps can gracefully branch on `isSupported()`.

## Migrating from `@capacitor-mlkit/text-recognition`

`@capgo/capacitor-ocr` provides a drop-in Capacitor 9 workflow that replaces ML Kit on iOS with Apple's native Vision framework (cutting app binary size dramatically) while keeping Google ML Kit on Android.

1. Swap the dependency and sync:

```bash
npm uninstall @capacitor-mlkit/text-recognition
npm install @capgo/capacitor-ocr
npx cap sync
```

2. Update imports and calls:

```typescript
// Before (@capacitor-mlkit/text-recognition)
import { TextRecognition } from '@capacitor-mlkit/text-recognition';

const result = await TextRecognition.recognizeText({
  path: imagePath,
});

// After (@capgo/capacitor-ocr)
import { Ocr } from '@capgo/capacitor-ocr';

const result = await Ocr.recognizeText({
  path: imagePath,
  // Also supports `base64`, `recognitionLevel`, `languages`, `usesLanguageCorrection`, `script`
});
```

Key differences to note when migrating:

- `Ocr.recognizeText()` accepts both `path` and `base64` inputs directly.
- `boundingBox` returns `{ left, top, width, height }` in top-left image pixel coordinates consistently on iOS and Android.
- On iOS, Apple Vision replaces the Google ML Kit iOS pod, removing CocoaPods ML Kit binary bloat and supporting Swift Package Manager (SPM) cleanly.

## Example App

The `example-app/` folder is linked via `file:..` and provides an interactive test harness for validating native OCR wiring during development.

## API

<!-- capgo-related-plugins:start -->
## Related Capgo Plugins

### Related & complementary Capgo plugins

- [`@capgo/camera-preview`](https://github.com/Cap-go/capacitor-camera-preview) ([docs](https://capgo.app/docs/plugins/camera-preview/)) — Offline on-device OCR text recognition (Apple Vision / Google ML Kit) on captured or existing images. Pairs directly with `capacitor-document-scanner` or `capacitor-camera-preview` to extract text from scanned pages or captured photos.
- [`@capgo/capacitor-document-scanner`](https://github.com/Cap-go/capacitor-document-scanner) ([docs](https://capgo.app/docs/plugins/document-scanner/)) — Pair document page capture (`capacitor-document-scanner`) with offline on-device text recognition (`capacitor-ocr`) to turn scanned pages into searchable text.

<!-- capgo-related-plugins:end -->

<docgen-index>

* [`recognizeText(...)`](#recognizetext)
* [`getSupportedLanguages(...)`](#getsupportedlanguages)
* [`isSupported()`](#issupported)
* [`getPluginVersion()`](#getpluginversion)
* [Interfaces](#interfaces)
* [Type Aliases](#type-aliases)

</docgen-index>

<docgen-api>
<!--Update the source file JSDoc comments and rerun docgen to update the docs below-->

Offline on-device OCR text recognition plugin powered by Apple Vision on iOS
and Google ML Kit on Android.

### recognizeText(...)

```typescript
recognizeText(options: RecognizeTextOptions) => Promise<RecognizeTextResult>
```

Run offline on-device OCR on an image provided via local path, URI, or Base64 string.

| Param         | Type                                                                  |
| ------------- | --------------------------------------------------------------------- |
| **`options`** | <code><a href="#recognizetextoptions">RecognizeTextOptions</a></code> |

**Returns:** <code>Promise&lt;<a href="#recognizetextresult">RecognizeTextResult</a>&gt;</code>

--------------------


### getSupportedLanguages(...)

```typescript
getSupportedLanguages(options?: GetSupportedLanguagesOptions | undefined) => Promise<GetSupportedLanguagesResult>
```

Return the list of BCP-47 language tags supported by the native OCR engine.

| Param         | Type                                                                                  |
| ------------- | ------------------------------------------------------------------------------------- |
| **`options`** | <code><a href="#getsupportedlanguagesoptions">GetSupportedLanguagesOptions</a></code> |

**Returns:** <code>Promise&lt;<a href="#getsupportedlanguagesresult">GetSupportedLanguagesResult</a>&gt;</code>

--------------------


### isSupported()

```typescript
isSupported() => Promise<IsSupportedResult>
```

Check whether offline on-device OCR is supported on the current platform.

**Returns:** <code>Promise&lt;<a href="#issupportedresult">IsSupportedResult</a>&gt;</code>

--------------------


### getPluginVersion()

```typescript
getPluginVersion() => Promise<PluginVersionResult>
```

Return the native or web plugin version identifier.

**Returns:** <code>Promise&lt;<a href="#pluginversionresult">PluginVersionResult</a>&gt;</code>

--------------------


### Interfaces


#### RecognizeTextResult

Result returned by `Ocr.recognizeText()`.

| Prop         | Type                     | Description                                                                               |
| ------------ | ------------------------ | ----------------------------------------------------------------------------------------- |
| **`text`**   | <code>string</code>      | Full recognized text across all blocks, joined by newlines.                               |
| **`blocks`** | <code>TextBlock[]</code> | Structured text blocks containing lines, elements, confidence scores, and bounding boxes. |


#### TextBlock

A logical paragraph or region of recognized text.

| Prop              | Type                                                | Description                                                       |
| ----------------- | --------------------------------------------------- | ----------------------------------------------------------------- |
| **`text`**        | <code>string</code>                                 | Combined recognized text content of the block.                    |
| **`confidence`**  | <code>number</code>                                 | Recognition confidence score between `0` and `1`, when available. |
| **`boundingBox`** | <code><a href="#boundingbox">BoundingBox</a></code> | Bounding box of the block in top-left image pixel coordinates.    |
| **`lines`**       | <code>TextLine[]</code>                             | Lines of text belonging to this block.                            |


#### BoundingBox

Axis-aligned bounding box in image pixel coordinates with origin at the top-left corner `(0, 0)`.

| Prop         | Type                | Description                                         |
| ------------ | ------------------- | --------------------------------------------------- |
| **`left`**   | <code>number</code> | Distance from the left edge of the image in pixels. |
| **`top`**    | <code>number</code> | Distance from the top edge of the image in pixels.  |
| **`width`**  | <code>number</code> | Width of the bounding box in pixels.                |
| **`height`** | <code>number</code> | Height of the bounding box in pixels.               |


#### TextLine

A single horizontal or tilted line of recognized text inside a text block.

| Prop              | Type                                                | Description                                                                           |
| ----------------- | --------------------------------------------------- | ------------------------------------------------------------------------------------- |
| **`text`**        | <code>string</code>                                 | Recognized text content of the line.                                                  |
| **`confidence`**  | <code>number</code>                                 | Recognition confidence score between `0` and `1`, when provided by the native engine. |
| **`boundingBox`** | <code><a href="#boundingbox">BoundingBox</a></code> | Bounding box of the line in top-left image pixel coordinates.                         |
| **`elements`**    | <code>TextElement[]</code>                          | Word/token elements detected within this line.                                        |


#### TextElement

A single recognized word or token inside a text line.

| Prop              | Type                                                | Description                                                                           |
| ----------------- | --------------------------------------------------- | ------------------------------------------------------------------------------------- |
| **`text`**        | <code>string</code>                                 | Recognized text content of the element.                                               |
| **`confidence`**  | <code>number</code>                                 | Recognition confidence score between `0` and `1`, when provided by the native engine. |
| **`boundingBox`** | <code><a href="#boundingbox">BoundingBox</a></code> | Bounding box of the element in top-left image pixel coordinates.                      |


#### RecognizeTextOptions

Options for `Ocr.recognizeText()`.

Provide either `path` or `base64`. If both are provided, `base64` takes precedence.

| Prop                         | Type                                                                | Description                                                                                                                                                                            | Default                 |
| ---------------------------- | ------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------- |
| **`path`**                   | <code>string</code>                                                 | Local filesystem path, `file://` URL, or Android `content://` URI to an image file.                                                                                                    |                         |
| **`base64`**                 | <code>string</code>                                                 | Base64-encoded image data, with or without a `data:image/...;base64,` data-URI prefix.                                                                                                 |                         |
| **`recognitionLevel`**       | <code><a href="#ocrrecognitionlevel">OcrRecognitionLevel</a></code> | Recognition level for Apple Vision on iOS. Ignored on Android.                                                                                                                         | <code>'accurate'</code> |
| **`languages`**              | <code>string[]</code>                                               | Preferred BCP-47 language codes (for example `['en-US', 'fr-FR']`) for Apple Vision on iOS. Ignored on Android, where script selection is controlled by `script`.                      |                         |
| **`usesLanguageCorrection`** | <code>boolean</code>                                                | Whether Apple Vision should apply language-model correction on iOS. Set to `false` for machine-readable codes such as passport MRZ lines, serial numbers, or SKUs. Ignored on Android. | <code>true</code>       |
| **`script`**                 | <code><a href="#ocrscript">OcrScript</a></code>                     | Target script recognizer for Google ML Kit on Android. Ignored on iOS.                                                                                                                 | <code>'latin'</code>    |


#### GetSupportedLanguagesResult

Supported language tags returned by `Ocr.getSupportedLanguages()`.

| Prop            | Type                  | Description                                                          |
| --------------- | --------------------- | -------------------------------------------------------------------- |
| **`languages`** | <code>string[]</code> | List of BCP-47 language codes supported by the on-device recognizer. |


#### GetSupportedLanguagesOptions

Options for `Ocr.getSupportedLanguages()`.

| Prop                   | Type                                                                | Description                                            | Default                 |
| ---------------------- | ------------------------------------------------------------------- | ------------------------------------------------------ | ----------------------- |
| **`recognitionLevel`** | <code><a href="#ocrrecognitionlevel">OcrRecognitionLevel</a></code> | Recognition level to query on iOS. Ignored on Android. | <code>'accurate'</code> |


#### IsSupportedResult

Capability check payload returned by `Ocr.isSupported()`.

| Prop            | Type                 | Description                                                                                           |
| --------------- | -------------------- | ----------------------------------------------------------------------------------------------------- |
| **`supported`** | <code>boolean</code> | `true` when on-device OCR is supported on the current platform (`iOS` and `Android`), `false` on web. |


#### PluginVersionResult

Plugin version payload returned by `Ocr.getPluginVersion()`.

| Prop          | Type                | Description                                                 |
| ------------- | ------------------- | ----------------------------------------------------------- |
| **`version`** | <code>string</code> | Version identifier returned by the platform implementation. |


### Type Aliases


#### OcrRecognitionLevel

Recognition accuracy/speed trade-off used by Apple Vision on iOS.

<code>'accurate' | 'fast'</code>


#### OcrScript

Script family used by Google ML Kit text recognition on Android.

The base plugin bundles the `'latin'` recognizer (`com.google.mlkit:text-recognition:16.0.1`).
Other scripts require adding the corresponding optional ML Kit artifact to your Android app's
`android/app/build.gradle`.

<code>'latin' | 'chinese' | 'devanagari' | 'japanese' | 'korean'</code>

</docgen-api>
