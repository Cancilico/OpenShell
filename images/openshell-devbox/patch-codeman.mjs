import { copyFileSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const packageRoot = process.argv[2];
const overridesCssSource = process.argv[3];

if (!packageRoot || !overridesCssSource) {
  throw new Error('usage: node patch-codeman.mjs <package-root> <overrides-css>');
}

function replaceOnce(label, source, searchValue, replacement) {
  if (!source.includes(searchValue)) {
    throw new Error(`expected ${label} pattern not found`);
  }
  return source.replace(searchValue, replacement);
}

function replaceIfPresent(source, searchValue, replacement) {
  return source.includes(searchValue) ? source.replace(searchValue, replacement) : source;
}

const publicDir = join(packageRoot, 'dist', 'web', 'public');
const terminalUiName = readdirSync(publicDir).find((name) => /^terminal-ui\..+\.js$/.test(name));

if (!terminalUiName) {
  throw new Error('terminal-ui asset not found');
}

const tmuxManagerPath = join(packageRoot, 'dist', 'tmux-manager.js');
let tmuxManager = readFileSync(tmuxManagerPath, 'utf8');
tmuxManager = replaceOnce(
  'shell fallback',
  tmuxManager,
  "return '$SHELL';",
  "return process.env.SHELL || '/bin/bash';"
);
writeFileSync(tmuxManagerPath, tmuxManager);

const indexHtmlPath = join(publicDir, 'index.html');
let indexHtml = readFileSync(indexHtmlPath, 'utf8');
indexHtml = indexHtml.replace(
  /<meta name="viewport" content="([^"]*?)viewport-fit=cover([^"]*?)">/,
  '<meta name="viewport" content="$1viewport-fit=cover, interactive-widget=resizes-content$2">'
);
if (!indexHtml.includes('interactive-widget=resizes-content')) {
  throw new Error('expected viewport meta pattern not found');
}
if (!indexHtml.includes('cancilico-codeman-overrides.css')) {
  indexHtml = replaceOnce(
    'override stylesheet insertion',
    indexHtml,
    '</head>',
    '  <link rel="stylesheet" href="cancilico-codeman-overrides.css">\n</head>'
  );
}
if (!indexHtml.includes(`${terminalUiName}?v=cancilico-20260319`)) {
  indexHtml = replaceOnce(
    'terminal ui cache busting',
    indexHtml,
    terminalUiName,
    `${terminalUiName}?v=cancilico-20260319`
  );
}
writeFileSync(indexHtmlPath, indexHtml);

const terminalUiPath = join(publicDir, terminalUiName);
let terminalUi = readFileSync(terminalUiPath, 'utf8');
terminalUi = replaceIfPresent(
  terminalUi,
  'const d=40,r=10,a=()=>{',
  'const d=MobileDetection.getDeviceType()==="mobile"?24:40,r=MobileDetection.getDeviceType()==="mobile"?8:10,a=()=>{'
);
terminalUi = replaceIfPresent(
  terminalUi,
  '},300)};window.addEventListener("resize",a)',
  '},MobileDetection.isTouchDevice()?120:300)};window.addEventListener("resize",a)'
);
terminalUi = replaceIfPresent(
  terminalUi,
  'return o?{cols:Math.max(o.cols,40),rows:Math.max(o.rows,10)}:null',
  'return o?{cols:Math.max(o.cols,MobileDetection.getDeviceType()==="mobile"?24:40),rows:Math.max(o.rows,MobileDetection.getDeviceType()==="mobile"?8:10)}:null'
);
writeFileSync(terminalUiPath, terminalUi);

copyFileSync(overridesCssSource, join(publicDir, 'cancilico-codeman-overrides.css'));
