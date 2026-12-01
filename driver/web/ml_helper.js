// Helper for client-side real ML image classification on Web using TensorFlow.js MobileNet.
(function () {
  let modelPromise = null;

  function getModel() {
    if (!modelPromise) {
      if (typeof mobilenet === 'undefined') {
        return Promise.reject(new Error('MobileNet ML library not loaded yet.'));
      }
      modelPromise = mobilenet.load({ version: 2, alpha: 1.0 });
    }
    return modelPromise;
  }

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
        img.onerror = () => reject(new Error('Could not decode captured image.'));
      });
      const predictions = await model.classify(img, 5);
      return JSON.stringify({ ok: true, predictions: predictions || [] });
    } catch (err) {
      return JSON.stringify({
        ok: false,
        error: err && err.message ? err.message : String(err),
        predictions: [],
      });
    } finally {
      if (url) {
        URL.revokeObjectURL(url);
      }
    }
  };
})();
