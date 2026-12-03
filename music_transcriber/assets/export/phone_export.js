// Classic-script twin of web/audio_exporter.js, driven by the Android
// WebView host (lib/utils/audio_export_interop_native.dart). Keep the
// processing steps in step with the web version.
(function () {
  var chunks = [];
  var MP3_KBPS = 128, FRAME = 1152, TAIL = 1.0, CHECKPOINTS = 20;

  function post(msg) { Export.postMessage(msg); }
  function toBytes() {
    var parts = chunks.map(function (b64) {
      var bin = atob(b64), a = new Uint8Array(bin.length);
      for (var i = 0; i < bin.length; i++) a[i] = bin.charCodeAt(i);
      return a;
    });
    chunks = [];
    var total = parts.reduce(function (n, p) { return n + p.length; }, 0);
    var out = new Uint8Array(total), off = 0;
    parts.forEach(function (p) { out.set(p, off); off += p.length; });
    return out.buffer;
  }
  function pcm16(f) {
    var o = new Int16Array(f.length);
    for (var i = 0; i < f.length; i++) {
      var s = Math.max(-1, Math.min(1, f[i]));
      o[i] = s < 0 ? s * 0x8000 : s * 0x7fff;
    }
    return o;
  }
  function encode(l, r, rate) {
    var enc = new lamejs.Mp3Encoder(2, rate, MP3_KBPS);
    var L = pcm16(l), R = pcm16(r), out = [], n = 0;
    for (var i = 0; i < L.length; i += FRAME) {
      var e = enc.encodeBuffer(L.subarray(i, i + FRAME), R.subarray(i, i + FRAME));
      if (e.length) { out.push(e); n += e.length; }
    }
    var f = enc.flush();
    if (f.length) { out.push(f); n += f.length; }
    var res = new Uint8Array(n), o = 0;
    out.forEach(function (c) { res.set(c, o); o += c.length; });
    return res;
  }
  function b64(bytes) {
    var s = '';
    for (var i = 0; i < bytes.length; i += 0x8000)
      s += String.fromCharCode.apply(null, bytes.subarray(i, i + 0x8000));
    return btoa(s);
  }

function sliceBuffer(buf, startSec, endSec) {
  const rate = buf.sampleRate;
  const from = Math.max(0, Math.floor(startSec * rate));
  const to = Math.min(buf.length, Math.ceil(endSec * rate));
  if (to - from <= 0) return buf;
  const out = new AudioBuffer({ length: to - from, numberOfChannels: buf.numberOfChannels, sampleRate: rate });
  for (let c = 0; c < buf.numberOfChannels; c++) {
    out.copyToChannel(buf.getChannelData(c).subarray(from, to), c);
  }
  return out;
}

  window.feed = function (b64chunk) { chunks.push(b64chunk); };

  window.run = async function (semitones, speed, startSec, endSec) {
    try {
      var tmp = new AudioContext();
      var decoded;
      try { decoded = await tmp.decodeAudioData(toBytes()); } finally { await tmp.close(); }
      if (endSec > startSec) decoded = sliceBuffer(decoded, startSec, endSec);
      var rate = decoded.sampleRate;
      var len = Math.ceil((decoded.duration / speed + TAIL) * rate);
      var ctx = new OfflineAudioContext(2, len, rate);
      var url = URL.createObjectURL(new Blob(
        [document.getElementById('proc').textContent], { type: 'text/javascript' }));
      await ctx.audioWorklet.addModule(url);
      var src = ctx.createBufferSource();
      src.buffer = decoded;
      var st = new AudioWorkletNode(ctx, 'soundtouch-processor', {
        numberOfInputs: 1, numberOfOutputs: 1, outputChannelCount: [2] });
      st.parameters.get('tempo').value = speed;
      st.parameters.get('pitchSemitones').value = semitones;
      src.connect(st); st.connect(ctx.destination); src.start(0);
      var total = len / rate;
      for (var i = 1; i < CHECKPOINTS; i++) {
        (function (k) {
          ctx.suspend((total * k) / CHECKPOINTS).then(function () {
            post('p:' + ((k / CHECKPOINTS) * 0.9));
            ctx.resume();
          });
        })(i);
      }
      var rendered = await ctx.startRendering();
      post('p:0.9');
      var l = rendered.getChannelData(0);
      var r = rendered.numberOfChannels > 1 ? rendered.getChannelData(1) : l;
      var mp3 = encode(l, r, rate);
      var step = 3 * 256 * 1024;
      for (var o = 0; o < mp3.length; o += step) post('d:' + b64(mp3.subarray(o, o + step)));
      post('done');
    } catch (e) { post('e:' + (e && e.message ? e.message : e)); }
  };
  post('ready');
})();
