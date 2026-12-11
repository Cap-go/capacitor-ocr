import { WebPlugin } from '@capacitor/core';

import type {
  GetSupportedLanguagesResult,
  IsSupportedResult,
  OcrPlugin,
  PluginVersionResult,
  RecognizeTextResult,
} from './definitions';

export class OcrWeb extends WebPlugin implements OcrPlugin {
  async recognizeText(): Promise<RecognizeTextResult> {
    throw this.unimplemented('On-device OCR text recognition is not implemented on web. Use iOS or Android.');
  }

  async getSupportedLanguages(): Promise<GetSupportedLanguagesResult> {
    return {
      languages: [],
    };
  }

  async isSupported(): Promise<IsSupportedResult> {
    return {
      supported: false,
    };
  }

  async getPluginVersion(): Promise<PluginVersionResult> {
    return {
      version: 'web',
    };
  }
}
