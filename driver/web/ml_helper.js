// Client-side ML (MobileNet v2), Number Plate OCR (Tesseract.js), and
// Live Camera Anti-Spoofing (motion/parallax, glare/backlight, Moire, flat-paper check).
(function () {
  let modelPromise = null;
  let ocrWorkerPromise = null;
  let prevGrayGrid = null;
  let staticFrameStreak = 0;

  function getModel() {
    if (!modelPromise) {
      if (typeof mobilenet === 'undefined') {
        return Promise.reject(new Error('MobileNet ML library not loaded yet.'));
      }
      modelPromise = mobilenet.load({ version: 2, alpha: 1.0 });
    }
    return modelPromise;
  }

  async function getOcrWorker() {
    if (!ocrWorkerPromise) {
      if (typeof Tesseract === 'undefined') {
        return null;
      }
      ocrWorkerPromise = (async () => {
        const worker = await Tesseract.createWorker('eng');
        await worker.setParameters({
          tessedit_char_whitelist: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789- ',
        });
        return worker;
      })();
    }
    return ocrWorkerPromise;
  }

  function analyzeAntiSpoof(img) {
    const w = 160;
    const h = 120;
    const canvas = document.createElement('canvas');
    canvas.width = w;
    canvas.height = h;
    const ctx = canvas.getContext('2d', { willReadFrequently: true });
    ctx.drawImage(img, 0, 0, w, h);
    const data = ctx.getImageData(0, 0, w, h).data;

    const gridW = 40;
    const gridH = 30;
    const stepX = w / gridW;
    const stepY = h / gridH;
    const currGrid = new Float32Array(gridW * gridH);

    let blueExcessSum = 0;
    let clippedHighlightCount = 0;
    let totalPixels = w * h;
    let lumaSum = 0;
    let lumaSqSum = 0;
    let moireHits = 0;

    // Sample grayscale grid for motion diff
    for (let gy = 0; gy < gridH; gy++) {
      for (let gx = 0; gx < gridW; gx++) {
        const px = Math.floor(gx * stepX + stepX * 0.5);
        const py = Math.floor(gy * stepY + stepY * 0.5);
        const idx = (py * w + px) * 4;
        currGrid[gy * gridW + gx] =
          0.299 * data[idx] + 0.587 * data[idx + 1] + 0.114 * data[idx + 2];
      }
    }

    // Compute pixel statistics: blue backlight bias, specular glare, luma variance, high-freq Moire
    for (let y = 1; y < h - 1; y++) {
      for (let x = 1; x < w - 1; x++) {
        const i = (y * w + x) * 4;
        const r = data[i];
        const g = data[i + 1];
        const b = data[i + 2];
        const luma = 0.299 * r + 0.587 * g + 0.114 * b;
        lumaSum += luma;
        lumaSqSum += luma * luma;

        if (b - r > 22 && luma > 90) blueExcessSum++;
        if (r > 246 && g > 246 && b > 246) clippedHighlightCount++;

        // Alternating +-+- pixel oscillation typical of LCD pixel grid Moire
        const leftL =
          0.299 * data[i - 4] + 0.587 * data[i - 3] + 0.114 * data[i - 2];
        const rightL =
          0.299 * data[i + 4] + 0.587 * data[i + 5] + 0.114 * data[i + 6];
        const d1 = luma - leftL;
        const d2 = rightL - luma;
        if (d1 * d2 < -320 && Math.abs(d1) > 14 && Math.abs(d2) > 14) {
          moireHits++;
        }
      }
    }

    const innerPixels = (w - 2) * (h - 2);
    const meanLuma = lumaSum / innerPixels;
    const variance = Math.max(0, lumaSqSum / innerPixels - meanLuma * meanLuma);
    const lumaStd = Math.sqrt(variance);
    const blueCastRatio = blueExcessSum / innerPixels;
    const glareRatio = clippedHighlightCount / totalPixels;
    const moireRatio = moireHits / innerPixels;

    let motionScore = 0.08;
    let isStaticReplay = false;
    if (prevGrayGrid && prevGrayGrid.length === currGrid.length) {
      let diffSum = 0;
      for (let k = 0; k < currGrid.length; k++) {
        diffSum += Math.abs(currGrid[k] - prevGrayGrid[k]) / 255.0;
      }
      motionScore = diffSum / currGrid.length;
      if (motionScore < 0.0025) {
        staticFrameStreak++;
      } else {
        staticFrameStreak = 0;
      }
      // Require natural camera movement after >= 3 static scans
      if (staticFrameStreak >= 3) {
        isStaticReplay = true;
      }
    }
    prevGrayGrid = currGrid;

    let spoofReason = null;
    if (moireRatio > 0.065) {
      spoofReason = 'Screen pixel grid / Moire pattern detected. Scan the real physical vehicle, not another screen.';
    } else if (blueCastRatio > 0.34 && glareRatio > 0.14) {
      spoofReason = 'Digital screen backlight / glare detected. Point camera at the real sewage tanker outdoors.';
    } else if (lumaStd < 12.0) {
      spoofReason = 'Flat low-depth surface / blank paper detected. Scan the real physical vehicle.';
    } else if (isStaticReplay) {
      spoofReason = 'Static frozen image detected. Move phone slightly while scanning the live vehicle.';
    }

    return {
      livenessPassed: spoofReason === null,
      motionScore: Number(motionScore.toFixed(4)),
      spoofReason,
      lumaStd: Number(lumaStd.toFixed(1)),
      moireRatio: Number(moireRatio.toFixed(4)),
    };
  }

  function buildOcrCanvas(img) {
    const maxW = 960;
    const scale = img.width > maxW ? maxW / img.width : 1;
    const w = Math.max(1, Math.round(img.width * scale));
    const h = Math.max(1, Math.round(img.height * scale));
    const canvas = document.createElement('canvas');
    canvas.width = w;
    canvas.height = h;
    const ctx = canvas.getContext('2d', { willReadFrequently: true });
    ctx.filter = 'grayscale(100%) contrast(165%)';
    ctx.drawImage(img, 0, 0, w, h);
    return canvas;
  }

  window.resetScannerLiveness = function () {
    prevGrayGrid = null;
    staticFrameStreak = 0;
  };

  window.classifyVehicleImage = async function (uint8Array) {
    let url = null;
    try {
      const model = await getModel();
      const blob = new Blob([uint8Array]);
      url = URL.createObjectURL(blob);
      const img = new Image();
      img.src = url;
      await new Promise((resolve, reject) => {
        img.onload = () => resolve();
        img.onerror = () => reject(new Error('Could not decode live frame.'));
      });

      const antiSpoof = analyzeAntiSpoof(img);
      const predictions = await model.classify(img, 5);

      let recognizedText = '';
      try {
        const worker = await getOcrWorker();
        if (worker) {
          const ocrCanvas = buildOcrCanvas(img);
          const ocrRes = await worker.recognize(ocrCanvas);
          recognizedText = (ocrRes && ocrRes.data && ocrRes.data.text) || '';
        }
      } catch (_) {
        // Ignore transient OCR error and keep classification output
      }

      return JSON.stringify({
        ok: true,
        predictions: predictions || [],
        recognizedText,
        livenessPassed: antiSpoof.livenessPassed,
        motionScore: antiSpoof.motionScore,
        spoofReason: antiSpoof.spoofReason,
      });
    } catch (err) {
      return JSON.stringify({
        ok: false,
        error: err && err.message ? err.message : String(err),
        predictions: [],
        recognizedText: '',
        livenessPassed: false,
        motionScore: 0,
        spoofReason: null,
      });
    } finally {
      if (url) {
        URL.revokeObjectURL(url);
      }
    }
  };
})();
