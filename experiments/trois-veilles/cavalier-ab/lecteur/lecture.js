"use strict";
const film = document.querySelector("#film");
const legend = document.querySelector("#legend");
const buttons = [...document.querySelectorAll("button[data-side]")];
const notes = {
  a:"Contours dessinés, points placés à la main, éclairage 3D.",
  b:"Images de la 3D repeintes en aplats, jouées comme des sprites."
};
let version = 0;
const clips = {};
function clip(side) {
  clips[side] ??= fetch(side + ".webm").then(async response => {
    if (!response.ok) throw new Error("Film indisponible");
    const bytes = await response.arrayBuffer();
    return URL.createObjectURL(new Blob([bytes], {type:"video/webm"}));
  }).catch(error => { delete clips[side];throw error; });
  return clips[side];
}
async function switchTo(next) {
  if (film.dataset.side === next) return;
  const seconds = film.currentTime, playing = !film.paused, request = ++version;
  film.pause();
  for (const button of buttons) button.setAttribute("aria-pressed", String(button.dataset.side === next));
  legend.textContent=notes[next];
  try {
    const source = await clip(next);
    if(request!==version)return;
    film.poster = "pose-" + next + ".webp";
    film.dataset.side=next;
    film.addEventListener("loadedmetadata", () => {
      if(request!==version)return;
      film.currentTime=Math.max(0,Math.min(Number.isFinite(seconds)?seconds:0,film.duration-.05));
      if (playing) film.play().catch(() => {});
    }, {once:true});
    film.src=source;
  } catch {
    if(request===version)legend.textContent="Le film n’a pas chargé. Réessaie en touchant son bouton.";
  }
}
for(const button of buttons)button.addEventListener("click",()=>switchTo(button.dataset.side));
switchTo("a");
clip("b").catch(() => {});
