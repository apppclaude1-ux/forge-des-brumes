"use strict";
const film = document.querySelector("#film");
const legend = document.querySelector("#legend");
const buttons = [...document.querySelectorAll("button[data-side]")];
const notes = {
  a:"Contours dessinés, points placés à la main, éclairage 3D.",
  b:"Images de la 3D repeintes en aplats, jouées comme des sprites."
};
let side = "a", version = 0;
async function switchTo(next) {
  if (next === side) return;
  const seconds = film.currentTime, playing = !film.paused, request = ++version;
  film.pause();
  film.src = next + ".webm";
  film.poster = "pose-" + next + ".webp";
  side=next;
  legend.textContent=notes[next];
  for (const button of buttons) button.setAttribute("aria-pressed", String(button.dataset.side === side));
  film.addEventListener("loadedmetadata", () => {
    if(request!==version)return;
    film.currentTime = Math.max(0, Math.min(Number.isFinite(seconds) ? seconds : 0, film.duration - .05));
    if (playing) film.play().catch(() => {});
  }, {once:true});
}
for(const button of buttons)button.addEventListener("click",()=>switchTo(button.dataset.side));
