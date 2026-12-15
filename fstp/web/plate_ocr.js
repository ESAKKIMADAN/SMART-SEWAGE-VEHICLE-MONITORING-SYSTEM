// Number-plate OCR for the browser / PWA build (Tesseract.js).
// The Android APK does NOT use this file - it uses Google ML Kit.
//
// window.fstpReadPlate(uint8Array) -> Promise<string>   (raw OCR text)
// The Dart side extracts and validates the plate; the guard can always correct it.
(function () {
  let workerPromise = null;

  async function getWorker() {
    if (typeof Tesseract === 'undefined') return null; // CDN not reachable
    if (!workerPromise) {
      workerPromise = (async () => {
        const worker = await Tesseract.createWorker('eng');
        await worker.setParameters({
          tessedit_char_whitelist: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789- ',
          tessedit_pageseg_mode: '11', // sparse text: plate somewhere in frame
        });
        return worker;
      })();
    }
    return workerPromise;
  }

  // Grayscale + contrast stretch + downscale: helps with dirty / low-light plates.
  async function prepare(bytes) {
    const bitmap = await createImageBitmap(new Blob([bytes]));
    const maxW = 1100;
    const scale = Math.min(1, maxW / bitmap.width);
    const w = Math.max(1, Math.round(bitmap.width * scale));
    const h = Math.max(1, Math.round(bitmap.height * scale));
    const canvas = document.createElement('canvas');
    canvas.width = w;
    canvas.height = h;
    const ctx = canvas.getContext('2d', { willReadFrequently: true });
    ctx.drawImage(bitmap, 0, 0, w, h);

    const img = ctx.getImageData(0, 0, w, h);
    const d = img.data;
    let min = 255, max = 0;
    for (let i = 0; i < d.length; i += 4) {
      const g = 0.299 * d[i] + 0.587 * d[i + 1] + 0.114 * d[i + 2];
      d[i] = d[i + 1] = d[i + 2] = g;
      if (g < min) min = g;
      if (g > max) max = g;
    }
    const range = Math.max(1, max - min);
    for (let i = 0; i < d.length; i += 4) {
      const v = ((d[i] - min) * 255) / range;
      d[i] = d[i + 1] = d[i + 2] = v;
    }
    ctx.putImageData(img, 0, 0);
    return canvas;
  }

  window.fstpReadPlate = async function (uint8Array) {
    try {
      const worker = await getWorker();
      if (!worker) return '';
      const canvas = await prepare(uint8Array);
      const res = await worker.recognize(canvas);
      return (res && res.data && res.data.text) || '';
    } catch (e) {
      console.warn('fstpReadPlate failed', e);
      return '';
    }
  };
})();
