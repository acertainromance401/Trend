import * as THREE from "./vendor/three.module.js";
import { OrbitControls } from "./vendor/OrbitControls.js";

const native = window.webkit?.messageHandlers?.globe;
const notify = (message) => native?.postMessage(message);
let scene, camera, renderer, controls, globe, texture;
let features = [];
let current = { counts: {}, selectedCode: null, homeCode: "KR", dark: false, reduceMotion: false, active: true, resetVersion: 0, zoomStep: 0 };
let targetCamera = null;
let disposed = false;
let textureKey = "";
const raycaster = new THREE.Raycaster();
const mapCanvas = document.createElement("canvas");
mapCanvas.width = 4096;
mapCanvas.height = 2048;
const mapContext = mapCanvas.getContext("2d");
const projection = d3.geoEquirectangular().scale(mapCanvas.width / (2 * Math.PI)).translate([mapCanvas.width / 2, mapCanvas.height / 2]);
const mapPath = d3.geoPath(projection, mapContext);

function codeFor(feature) {
  const code = feature.properties.ISO_A2_EH;
  return /^[A-Z]{2}$/.test(code) ? code : null;
}

function coordinatesFor(feature) {
  return [Number(feature.properties.LABEL_X), Number(feature.properties.LABEL_Y)];
}

function positionFor(longitude, latitude, radius = 1) {
  const longitudeRadians = THREE.MathUtils.degToRad(longitude);
  const latitudeRadians = THREE.MathUtils.degToRad(latitude);
  return new THREE.Vector3(
    radius * Math.cos(latitudeRadians) * Math.cos(longitudeRadians),
    radius * Math.sin(latitudeRadians),
    -radius * Math.cos(latitudeRadians) * Math.sin(longitudeRadians)
  );
}

function intensityFor(code) {
  const maximum = Math.max(1, ...Object.values(current.counts));
  return Math.log1p(current.counts[code] || 0) / Math.log1p(maximum);
}

function activityColor(intensity) {
  const stops = [[238, 242, 255], [88, 101, 242], [38, 43, 126]];
  const scaled = THREE.MathUtils.clamp(intensity, 0, 1) * 2;
  const segment = Math.min(1, Math.floor(scaled));
  const fraction = scaled - segment;
  return `rgb(${stops[segment].map((value, index) => Math.round(value + (stops[segment + 1][index] - value) * fraction)).join(",")})`;
}

function paintMap() {
  const key = JSON.stringify([current.counts, current.dark, current.selectedCode]);
  if (key === textureKey) return;
  textureKey = key;
  mapContext.fillStyle = current.dark ? "#25282d" : "#edf0f3";
  mapContext.fillRect(0, 0, mapCanvas.width, mapCanvas.height);
  mapContext.beginPath();
  mapPath(d3.geoGraticule10());
  mapContext.strokeStyle = current.dark ? "#393d43" : "#dce1e6";
  mapContext.lineWidth = 0.6;
  mapContext.stroke();
  for (const feature of features) {
    const code = codeFor(feature);
    mapContext.beginPath();
    mapPath(feature);
    mapContext.fillStyle = current.counts[code] > 0 ? activityColor(intensityFor(code)) : (current.dark ? "#828891" : "#d5dae0");
    mapContext.fill();
  }
  for (const feature of features) {
    mapContext.beginPath();
    mapPath(feature);
    mapContext.lineJoin = "round";
    mapContext.strokeStyle = "#34394e";
    mapContext.lineWidth = 2.4;
    mapContext.stroke();
    mapContext.strokeStyle = "#f4f5ff";
    mapContext.lineWidth = 1.1;
    mapContext.stroke();
  }
  if (current.selectedCode) {
    mapContext.save();
    mapContext.lineCap = "round";
    for (const feature of features.filter((item) => codeFor(item) === current.selectedCode)) {
      mapContext.beginPath();
      mapPath(feature);
      mapContext.shadowColor = "#5865f2";
      mapContext.shadowBlur = 24;
      mapContext.strokeStyle = "#20245f";
      mapContext.lineWidth = 18;
      mapContext.stroke();
      mapContext.shadowBlur = 0;
      mapContext.strokeStyle = "#5865f2";
      mapContext.lineWidth = 11;
      mapContext.stroke();
      mapContext.strokeStyle = "#ffffff";
      mapContext.lineWidth = 4.5;
      mapContext.stroke();
    }
    mapContext.restore();
  }
  texture.needsUpdate = true;
}

function focusCountry(code, immediate = false) {
  const feature = features.find((item) => codeFor(item) === code);
  const coordinates = feature ? coordinatesFor(feature) : [0, 20];
  const target = positionFor(...coordinates, 3.3);
  if (immediate || current.reduceMotion || !current.active) {
    camera.position.copy(target);
    camera.lookAt(0, 0, 0);
    controls.update();
    targetCamera = null;
  } else {
    targetCamera = target;
  }
}

function resize() {
  if (!renderer || disposed) return;
  const width = Math.max(1, document.body.clientWidth);
  const height = Math.max(1, document.body.clientHeight);
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  renderer.setSize(width, height);
  camera.aspect = width / height;
  camera.fov = camera.aspect < 1 ? THREE.MathUtils.radToDeg(2 * Math.atan(Math.tan(THREE.MathUtils.degToRad(42 / 2)) / camera.aspect)) : 42;
  camera.updateProjectionMatrix();
  renderer.render(scene, camera);
}

function animate() {
  if (targetCamera) {
    camera.position.lerp(targetCamera, 0.12);
    if (camera.position.distanceTo(targetCamera) < 0.003) {
      camera.position.copy(targetCamera);
      targetCamera = null;
    }
    camera.lookAt(0, 0, 0);
  }
  controls.update();
}

function selectAt(clientX, clientY) {
  const bounds = renderer.domElement.getBoundingClientRect();
  const pointer = new THREE.Vector2((clientX - bounds.left) / bounds.width * 2 - 1, -(clientY - bounds.top) / bounds.height * 2 + 1);
  raycaster.setFromCamera(pointer, camera);
  const surface = raycaster.intersectObject(globe)[0];
  if (!surface) return;
  const point = surface.point.clone().normalize();
  const longitude = THREE.MathUtils.radToDeg(Math.atan2(-point.z, point.x));
  const latitude = THREE.MathUtils.radToDeg(Math.asin(THREE.MathUtils.clamp(point.y, -1, 1)));
  const code = codeFor(features.find((feature) => d3.geoContains(feature, [longitude, latitude])) || { properties: {} });
  if (!code) return;
  window.wavyGlobe.update({ ...current, selectedCode: code });
  notify({ type: "country", code });
  window.dispatchEvent(new CustomEvent("wavy-country-selected", { detail: { code } }));
}

function installGestures() {
  const pointers = new Set();
  let start = null;
  let moved = false;
  const canvas = renderer.domElement;
  canvas.addEventListener("pointerdown", (event) => {
    pointers.add(event.pointerId);
    if (pointers.size > 1) moved = true;
    else { start = { x: event.clientX, y: event.clientY, time: performance.now() }; moved = false; }
    targetCamera = null;
  });
  canvas.addEventListener("pointermove", (event) => {
    if (start && Math.hypot(event.clientX - start.x, event.clientY - start.y) > 8) moved = true;
  });
  canvas.addEventListener("pointerup", (event) => {
    if (start && !moved && pointers.size === 1 && performance.now() - start.time < 550) selectAt(event.clientX, event.clientY);
    pointers.delete(event.pointerId);
    if (!pointers.size) start = null;
  });
  canvas.addEventListener("pointercancel", (event) => { pointers.delete(event.pointerId); moved = true; start = null; });
}

window.wavyGlobe = {
  initialize(geography) {
    if (globe) return;
    features = geography.features.map((feature) => {
      if (d3.geoArea(feature) <= Math.PI * 2) return feature;
      const geometry = feature.geometry;
      const coordinates = geometry.type === "Polygon"
        ? geometry.coordinates.map((ring) => [...ring].reverse())
        : geometry.coordinates.map((polygon) => polygon.map((ring) => [...ring].reverse()));
      return { ...feature, geometry: { ...geometry, coordinates } };
    });
    scene = new THREE.Scene();
    camera = new THREE.PerspectiveCamera(42, 1, 0.1, 30);
    renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
    renderer.outputColorSpace = THREE.SRGBColorSpace;
    renderer.setClearColor(0x000000, 0);
    document.body.appendChild(renderer.domElement);
    controls = new OrbitControls(camera, renderer.domElement);
    controls.addEventListener("change", () => renderer.render(scene, camera));
    controls.enablePan = false;
    controls.enableDamping = true;
    controls.dampingFactor = 0.08;
    controls.minDistance = 2.05;
    controls.maxDistance = 5;
    controls.rotateSpeed = 0.6;
    controls.zoomSpeed = 0.7;
    controls.minPolarAngle = 0.04;
    controls.maxPolarAngle = Math.PI - 0.04;
    texture = new THREE.CanvasTexture(mapCanvas);
    texture.colorSpace = THREE.SRGBColorSpace;
    texture.anisotropy = Math.min(8, renderer.capabilities.getMaxAnisotropy());
    globe = new THREE.Mesh(new THREE.SphereGeometry(1, 96, 64), new THREE.MeshPhongMaterial({ map: texture, shininess: 12, specular: 0x222222 }));
    scene.add(globe);
    scene.add(new THREE.AmbientLight(0xffffff, 1.5));
    const light = new THREE.DirectionalLight(0xffffff, 0.6);
    light.position.set(3, 5, 4);
    scene.add(light);
    installGestures();
    window.addEventListener("resize", resize);
    renderer.domElement.addEventListener("webglcontextlost", (event) => { event.preventDefault(); notify({ type: "error" }); });
    paintMap();
    focusCountry(current.homeCode, true);
    resize();
    renderer.setAnimationLoop(animate);
    window.dispatchEvent(new Event("wavy-globe-ready"));
  },

  update(next) {
    const previous = current;
    current = { ...current, ...next };
    if (!globe) return;
    controls.enableDamping = !current.reduceMotion;
    controls.enabled = current.active;
    if (current.reduceMotion && targetCamera) {
      camera.position.copy(targetCamera);
      targetCamera = null;
    }
    if (current.homeCode !== previous.homeCode || current.resetVersion !== previous.resetVersion) focusCountry(current.homeCode);
    if (current.selectedCode && current.selectedCode !== previous.selectedCode) focusCountry(current.selectedCode);
    if (current.zoomStep !== previous.zoomStep) {
      targetCamera = null;
      camera.position.setLength(THREE.MathUtils.clamp(camera.position.length() * Math.pow(0.82, current.zoomStep - previous.zoomStep), controls.minDistance, controls.maxDistance));
    }
    paintMap();
    renderer.setAnimationLoop(current.active ? animate : null);
    controls.update();
    renderer.render(scene, camera);
  },

  dispose() {
    disposed = true;
    window.removeEventListener("resize", resize);
    renderer?.setAnimationLoop(null);
    controls?.dispose();
    scene?.traverse((object) => { if (object.isMesh) { object.geometry.dispose(); object.material.dispose(); } });
    texture?.dispose();
    renderer?.dispose();
  }
};

window.addEventListener("error", () => notify({ type: "error" }));
window.addEventListener("unhandledrejection", () => notify({ type: "error" }));
if (native) {
  notify({ type: "ready" });
} else {
  fetch("./countries.geojson")
    .then((response) => { if (!response.ok) throw new Error("Country map unavailable"); return response.json(); })
    .then((geography) => window.wavyGlobe.initialize(geography));
}