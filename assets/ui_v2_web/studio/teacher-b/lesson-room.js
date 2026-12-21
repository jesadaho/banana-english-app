import { teacherB2F } from './teacher-b2f.js';
import { room as roomFront } from './room-front.js';
import { frontLux } from './lux.js';

const canvas = document.getElementById('c');
const g = canvas.getContext('2d');
const bg = document.createElement('canvas');
bg.width = 1200;
bg.height = 760;
roomFront(bg.getContext('2d'));

const REST = {
  crouch: 0, hipX: 0, bend: 0, headTilt: 0, lookX: 0, lookY: 0, happy: 0,
  armL: [0.2, 0.12, 0], armR: [0.2, 0.12, 0],
};
const MOOD = {
  idle: {},
  wave: { armR: [1.5, 1.4, 0], headTilt: -0.12 },
  openR: { armR: [0.75, 1.45, 0.1], headTilt: 0.1, bend: 0.03, lookX: 0.4 },
  openL: { armL: [0.75, 1.45, 0.1], headTilt: -0.12, bend: -0.03, lookX: -0.4 },
  both: { armL: [0.8, 1.4, 0.1], armR: [0.8, 1.4, 0.1], crouch: -4 },
  listen: { armR: [1.5, 1.6, 0.1], headTilt: 0.24, bend: 0.07, lookX: 0.2 },
  think: { armR: [1.3, 1.95, 0], headTilt: -0.2, lookX: 0.5, lookY: -0.8 },
  ask: { armL: [0.55, 1.15, 0.3], armR: [0.55, 1.15, 0.3], headTilt: 0.2 },
  yay: { armL: [0.8, 1.95, 0], armR: [0.8, 1.95, 0], happy: 1, crouch: -10 },
  combo: { armL: [1.05, 2.15, 0], armR: [1.05, 2.15, 0], happy: 1, crouch: -22 },
  thumb: { armR: [0.75, 1.95, 0], headTilt: -0.1, happy: 1 },
  kind: { armL: [0.6, 1.3, 0.2], headTilt: 0.18, bend: 0.04 },
};
const IDLE_BEATS = ['openR', 'openL', 'both'];
const HANDS_FOR = {
  wave: { L: 'mitt', R: 'open' },
  openR: { L: 'mitt', R: 'open' },
  openL: { L: 'open', R: 'mitt' },
  both: { L: 'open', R: 'open' },
  listen: { L: 'mitt', R: 'open' },
  think: { L: 'mitt', R: 'point' },
  ask: { L: 'open', R: 'open' },
  yay: { L: 'up', R: 'up' },
  combo: { L: 'up', R: 'up' },
  thumb: { L: 'mitt', R: 'up' },
  kind: { L: 'open', R: 'mitt' },
};

let requested = 'wave';
let openingWave = true;
let mood = 'wave';
let moodAt = 0;
let mouth = 0;
let blink = 0;
let blinkAt = 1.4;
let fidget = null;
let fidgetUntil = 0;
let nextFidget = 3.2;
const started = performance.now();
let last = started;
const val = {};
for (const key of Object.keys(REST)) {
  val[key] = Array.isArray(REST[key]) ? [...REST[key]] : REST[key];
}

function setMood(next) {
  if (!MOOD[next] || next === mood) return;
  mood = next;
  moodAt = (performance.now() - started) / 1000;
}

window.setLessonPose = (nextMood, nextMouth) => {
  if (nextMood && MOOD[nextMood]) {
    requested = nextMood;
    openingWave = false;
  }
  if (typeof nextMouth === 'number') mouth = Math.max(0, Math.min(1, nextMouth));
};
window.addEventListener('message', (event) => {
  let data = event.data;
  if (typeof data === 'string') {
    try { data = JSON.parse(data); } catch (_) { return; }
  }
  if (!data || data.type !== 'lesson-pose') return;
  window.setLessonPose(data.mood, data.mouth);
});

function follow(current, goal, dt) {
  if (Array.isArray(goal)) {
    return goal.map((part, i) => current[i] + (part - current[i]) * Math.min(1, dt * 10));
  }
  return current + (goal - current) * Math.min(1, dt * 10);
}

function frame(now) {
  const t = (now - started) / 1000;
  const dt = Math.min(0.05, (now - last) / 1000);
  last = now;
  if (openingWave && t > 2.4 && requested === 'wave') {
    requested = 'idle';
    openingWave = false;
  }

  let shown = requested;
  if (requested === 'idle' && mouth < 0.05) {
    if (fidget && t < fidgetUntil) shown = fidget;
    else {
      fidget = null;
      if (t > nextFidget) {
        fidget = IDLE_BEATS[Math.floor(Math.random() * IDLE_BEATS.length)];
        fidgetUntil = t + 1.15;
        nextFidget = fidgetUntil + 2.4 + Math.random() * 2.2;
        shown = fidget;
      }
    }
  } else {
    fidget = null;
  }
  setMood(shown);

  const age = Math.max(0, t - moodAt);
  const target = { ...REST, ...(MOOD[mood] || {}) };
  target.crouch += 1.6 * Math.sin(t * 2.1) - mouth * 3;
  target.hipX += 3 * Math.sin(t * 0.9);
  target.bend += 0.012 * Math.sin(t * 1.1);
  target.headTilt += 0.04 * Math.sin(t * 1.7);
  if (mood === 'wave') {
    target.armR = [target.armR[0], target.armR[1] + 0.34 * Math.sin(t * 12), target.armR[2]];
  }
  if (mood === 'listen') target.crouch += 4 * Math.max(0, Math.sin(t * 3.4));
  if (mood === 'yay') target.crouch -= 10 * Math.abs(Math.sin(age * 6)) * Math.exp(-age * 0.9);
  if (mood === 'combo') target.crouch -= 18 * Math.abs(Math.sin(age * 7)) * Math.exp(-age * 0.55);
  for (const key of Object.keys(REST)) val[key] = follow(val[key], target[key], dt);
  if (t > blinkAt + 0.16) blinkAt = t + 1.6 + Math.random() * 2.4;
  blink = t > blinkAt ? Math.sin(Math.max(0, Math.min(1, (t - blinkAt) / 0.16)) * Math.PI) : 0;

  const hands = HANDS_FOR[mood] || { L: 'mitt', R: 'mitt' };
  const faceMood = mood === 'combo' ? 'yay' : mood;
  g.setTransform(1, 0, 0, 1, 0, 0);
  g.fillStyle = '#F7EBCF';
  g.fillRect(0, 0, 1084, 680);
  g.drawImage(bg, -58, -40);
  teacherB2F(g, t, {
    ...val,
    mood: faceMood,
    age,
    time: t,
    look: [val.lookX, val.lookY],
    eyes: val.happy > 0.5 ? 'happy' : 'open',
    mouth,
    blink,
    handL: hands.L,
    handR: hands.R,
  }, 544, 110, 0.302);
  frontLux(g, mood === 'combo' ? 'yay' : mood, age, t, true);
  requestAnimationFrame(frame);
}

requestAnimationFrame(frame);
