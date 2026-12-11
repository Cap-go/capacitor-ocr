import './style.css';

import { Capacitor } from '@capacitor/core';
import { Ocr } from '@capgo/capacitor-ocr';

// @capgo/capacitor-updater has no Capacitor 9 release yet. No-op stand-in for the example app until it does.
const CapacitorUpdater = {
  notifyAppReady: async () => undefined,
};

const output = document.getElementById('plugin-output');
const imageInput = document.getElementById('image-input');
const recognitionLevelSelect = document.getElementById('recognition-level');
const scriptSelect = document.getElementById('script-select');
const runOcrButton = document.getElementById('run-ocr');
const checkSupportedButton = document.getElementById('check-supported');
const getLanguagesButton = document.getElementById('get-languages');
const versionButton = document.getElementById('get-version');

const setOutput = (value) => {
  output.textContent = typeof value === 'string' ? value : JSON.stringify(value, null, 2);
};

const readFileAsDataUrl = (file) =>
  new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(String(reader.result ?? ''));
    reader.onerror = () => reject(reader.error ?? new Error('Failed to read image file.'));
    reader.readAsDataURL(file);
  });

if (Capacitor.isNativePlatform()) {
  void CapacitorUpdater.notifyAppReady().catch((error) => {
    console.error('CapacitorUpdater.notifyAppReady failed', error);
  });
}

runOcrButton.addEventListener('click', async () => {
  try {
    const file = imageInput.files?.[0];
    if (!file) {
      setOutput('Select an image file first.');
      return;
    }

    const base64 = await readFileAsDataUrl(file);
    const result = await Ocr.recognizeText({
      base64,
      recognitionLevel: recognitionLevelSelect.value,
      script: scriptSelect.value,
      usesLanguageCorrection: true,
    });
    setOutput(result);
  } catch (error) {
    setOutput(`Error: ${error?.message ?? error}`);
  }
});

checkSupportedButton.addEventListener('click', async () => {
  try {
    const result = await Ocr.isSupported();
    setOutput(result);
  } catch (error) {
    setOutput(`Error: ${error?.message ?? error}`);
  }
});

getLanguagesButton.addEventListener('click', async () => {
  try {
    const result = await Ocr.getSupportedLanguages({
      recognitionLevel: recognitionLevelSelect.value,
    });
    setOutput(result);
  } catch (error) {
    setOutput(`Error: ${error?.message ?? error}`);
  }
});

versionButton.addEventListener('click', async () => {
  try {
    const result = await Ocr.getPluginVersion();
    setOutput(result);
  } catch (error) {
    setOutput(`Error: ${error?.message ?? error}`);
  }
});
