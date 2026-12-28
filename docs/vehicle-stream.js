// Godot owns prioritisation and retries. Only one model may occupy the
// download buffer or the temporary filesystem slot at a time.
(() => {
  const files = window.KadavuVehicleFiles;
  const path = '/tmp/kadavu-vehicle.res';
  let pending = false, result = '';

  async function stage([url, size]) {
    if (!url || !Number.isSafeInteger(size) || size < 8 || size > 32 * 1024 * 1024) {
      throw Error('Invalid vehicle file metadata');
    }
    const controller = new AbortController();
    const launch = window.KadavuGraphics?.signal;
    const cancel = () => controller.abort();
    launch?.addEventListener('abort',cancel,{once:true});
    const timeout = setTimeout(() => controller.abort(), 45000);
    try {
      if (launch?.aborted) throw Error('Renderer stopped');
      const response = await fetch(url, {cache:'force-cache', signal:controller.signal});
      if (!response.ok || !response.body) throw Error('Vehicle download failed (' + response.status + ')');
      const reader = response.body.pipeThrough(new DecompressionStream('gzip')).getReader();
      const bytes = new Uint8Array(size);
      let offset = 0;
      while (true) {
        const {done, value} = await reader.read();
        if (done) break;
        if (value.byteLength > size - offset) throw Error('Oversized vehicle file');
        bytes.set(value, offset);
        offset += value.byteLength;
      }
      if (controller.signal.aborted || offset !== size) throw Error('Incomplete vehicle file');
      // The uncompressed Godot resources have an RSRC header and footer.
      const view = new DataView(bytes.buffer);
      if (view.getUint32(0) !== 0x52535243 || view.getUint32(size - 4) !== 0x52535243) {
        throw Error('Invalid vehicle resource');
      }
      window.KadavuGraphics.engine.copyToFS(path, bytes.buffer);
    } catch (error) {
      controller.abort();
      throw error;
    } finally {
      launch?.removeEventListener('abort',cancel);
      clearTimeout(timeout);
    }
  }

  window.KadavuVehicles = {
    playable: false,
    request(key) {
      if (window.KadavuGraphics?.signal?.aborted || pending || result || !files || !Object.hasOwn(files, key)) return false;
      pending = true;
      stage(files[key]).then(() => {
        result = key;
        pending = false;
      }, error => {
        result = '!' + key;
        pending = false;
        console.warn('Vehicle detail unavailable', key, error.message);
      });
      return true;
    },
    // The caller consumes the file and unlinks it before requesting another.
    poll() {
      const value = result;
      result = '';
      return value;
    }
  };
})();
