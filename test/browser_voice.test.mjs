import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const bridge = readFileSync(new URL('../tools/webdemo/bridge.js', import.meta.url), 'utf8');

function browser(getUserMedia) {
  let message, processor;
  class AudioContext {
    sampleRate = 48000;
    async resume() {}
    async close() {}
    createMediaStreamSource() { return {connect() {}, disconnect() {}}; }
    createScriptProcessor() {
      processor = {connect() {}, disconnect() {}};
      return processor;
    }
  }
  const synthesis = {cancel() {}, speak(value) { message = value; }};
  const window = {AudioContext, speechSynthesis: synthesis, addEventListener() {}};
  vm.runInNewContext(bridge, {
    window, navigator: {mediaDevices: {getUserMedia}}, btoa,
    SpeechSynthesisUtterance: class {constructor(text) {this.text = text;}},
  });
  return {voice: window.bilvok, message: () => message, samples: values =>
    processor.onaudioprocess({inputBuffer: {getChannelData: () => values}})};
}

test('browser speech resolves on playback completion or interruption', async () => {
  const {voice, message} = browser();
  const first = voice.speak('Hello', 'en-IN');
  assert.equal(message().lang, 'en-IN');
  let ended = false;
  first.then(() => { ended = true; });
  await Promise.resolve();
  assert.equal(ended, false);
  message().onend();
  await first;
  const second = voice.speak('ഹലോ', 'ml-IN');
  voice.stopSpeaking();
  await second;
  assert.equal(message().onend, null);
});

test('browser capture meters audio and stops tracks before returning the WAV', async () => {
  let stops = 0;
  const {voice, samples} = browser(async () => ({getTracks: () => [{stop() {stops++;}}]}));
  assert.equal(await voice.start(), '');
  samples(new Float32Array(960).fill(0.25));
  assert.ok(voice.level() > 0);
  const wav = Buffer.from(await voice.end(), 'base64');
  assert.equal(wav.toString('ascii', 0, 4), 'RIFF');
  assert.equal(wav.readUInt32LE(24), 16000);
  assert.equal(wav.readUInt32LE(40), 640);
  assert.equal(stops, 1);
  assert.equal(voice.level(), 0);
});

test('closing a session while permission is pending releases a late microphone stream', async () => {
  let allow, stopped = false;
  const {voice} = browser(() => new Promise(resolve => { allow = resolve; }));
  const start = voice.start();
  await new Promise(resolve => setImmediate(resolve));
  voice.cancel();
  allow({getTracks: () => [{stop() {stopped = true;}}]});
  assert.ok(await start);
  assert.ok(stopped);
  assert.equal(await voice.end(), '');
});
